// rdo LIST THREADS   writes BC7 pictures anew so that they pack better; every line of LIST: IN OUT WIDTH HEIGHT LEVELS LAMBDA CAP
// The card reads the same format at the same size. A block may take its two end colours from a block written a little earlier, and among the steps between them those that
// are frequent anyway, as long as what that saves is worth the error: a texel moves by a step or two of 255, less where the picture is smooth, and a block that would
// suffer stays as it was. Based on how zstd counts: a repetition costs its distance, everything else a Huffman code.
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <sstream>
#include <string>
#include <thread>
#include <vector>
#include "bc7_tables.h"

static float HIDES = 1e9f;
static const int TOPS = 12;
static const int W2[4] = {0, 21, 43, 64}, W3[8] = {0, 9, 18, 27, 37, 46, 55, 64}, W4[16] = {0, 4, 9, 13, 17, 21, 26, 30, 34, 38, 43, 47, 51, 55, 60, 64};
struct Mode { int ns, pb, rb, isb, cb, ab, epb, spb, ib, ib2; };
static const Mode MODES[8] = {{3, 4, 0, 0, 4, 0, 1, 0, 3, 0}, {2, 6, 0, 0, 6, 0, 0, 1, 3, 0}, {3, 6, 0, 0, 5, 0, 0, 0, 2, 0}, {2, 6, 0, 0, 7, 0, 1, 0, 2, 0},
	{1, 0, 2, 1, 5, 6, 0, 0, 2, 3}, {1, 0, 2, 0, 7, 8, 0, 0, 2, 2}, {1, 0, 0, 0, 7, 7, 1, 0, 4, 0}, {2, 6, 0, 0, 5, 5, 1, 0, 2, 0}};

struct Reader {
	uint64_t lo, hi; int at = 0;
	explicit Reader(const uint8_t *b) { memcpy(&lo, b, 8); memcpy(&hi, b + 8, 8); }
	uint32_t get(int n) {
		if (n == 0) return 0;
		uint64_t v = at >= 64 ? hi >> (at - 64) : at == 0 ? lo : (lo >> at) | (hi << (64 - at));
		at += n; return uint32_t(v & ((1ull << n) - 1));
	}
};

static void decode(const uint8_t *b, uint8_t out[16][4]) {
	int mode = 0;
	while (mode < 8 && !((b[0] >> mode) & 1)) mode++;
	if (mode == 8) { memset(out, 0, 64); return; }
	const Mode &m = MODES[mode];
	Reader r(b); r.get(mode + 1);
	int part = r.get(m.pb), rot = r.get(m.rb), swap = r.get(m.isb), ep[6][4], many = m.ns * 2, cb = m.cb, ab = m.ab;
	for (int c = 0; c < 3; c++) for (int e = 0; e < many; e++) ep[e][c] = r.get(m.cb);
	for (int e = 0; e < many; e++) ep[e][3] = m.ab ? r.get(m.ab) : 255;
	if (m.epb) for (int e = 0; e < many; e++) { int p = r.get(1); for (int c = 0; c < (m.ab ? 4 : 3); c++) ep[e][c] = ep[e][c] << 1 | p; }
	if (m.spb) for (int s = 0; s < m.ns; s++) { int p = r.get(1); for (int e = 0; e < 2; e++) for (int c = 0; c < 3; c++) ep[s * 2 + e][c] = ep[s * 2 + e][c] << 1 | p; }
	if (m.epb || m.spb) { cb++; if (m.ab) ab++; }
	for (int e = 0; e < many; e++) for (int c = 0; c < 4; c++) {
		int bits = c < 3 ? cb : ab;
		if (c == 3 && !m.ab) continue;
		if (bits < 8) ep[e][c] = ep[e][c] << (8 - bits) | ep[e][c] >> (2 * bits - 8);
	}
	int first[16], second[16];
	for (int i = 0; i < 16; i++) {
		int s = m.ns == 1 ? 0 : m.ns == 2 ? PART2[part][i] : PART3[part][i];
		bool anchor = i == 0 || (m.ns == 2 && i == ANCHOR2[part]) || (m.ns == 3 && (i == ANCHOR3A[part] || i == ANCHOR3B[part]));
		(void)s; first[i] = r.get(m.ib - (anchor ? 1 : 0));
	}
	if (m.ib2) for (int i = 0; i < 16; i++) second[i] = r.get(m.ib2 - (i == 0 ? 1 : 0));
	auto weight = [](int bits, int i) { return bits == 2 ? W2[i] : bits == 3 ? W3[i] : W4[i]; };
	for (int i = 0; i < 16; i++) {
		int s = m.ns == 1 ? 0 : m.ns == 2 ? PART2[part][i] : PART3[part][i];
		int wc = weight(m.ib, first[i]), wa = wc;
		if (m.ib2) { wa = weight(m.ib2, second[i]); if (swap) std::swap(wc, wa); }
		for (int c = 0; c < 4; c++) { int w = c < 3 ? wc : wa; out[i][c] = uint8_t(((64 - w) * ep[s * 2][c] + w * ep[s * 2 + 1][c] + 32) >> 6); }
		if (rot) std::swap(out[i][3], out[i][rot - 1]);
	}
}

struct Pair { uint8_t bytes[8]; float e0[3], d[3], inv; int e0i[3], e1i[3]; int at; };		// the first half of a block of mode 6, opaque
static Pair pair_of(const int a[3], const int b[3], int at) {			// a, b: 7 bits each
	Pair p; uint64_t v = 64; int s = 7;
	for (int c = 0; c < 3; c++) { v |= uint64_t(a[c]) << s; s += 7; v |= uint64_t(b[c]) << s; s += 7; }
	v |= 127ull << s; s += 7; v |= 127ull << s; s += 7; v |= 1ull << s;
	memcpy(p.bytes, &v, 8); float len = 0;
	for (int c = 0; c < 3; c++) { p.e0i[c] = a[c] * 2 + 1; p.e1i[c] = b[c] * 2 + 1; p.e0[c] = p.e0i[c]; p.d[c] = p.e1i[c] - p.e0i[c]; len += p.d[c] * p.d[c]; }
	p.inv = len > 0 ? 15.0f / len : 0; p.at = at; return p;
}
static float quick(const Pair &p, const float px[3][16]) {
	float sum = 0;
	for (int i = 0; i < 16; i++) {
		float a = px[0][i] - p.e0[0], b = px[1][i] - p.e0[1], c = px[2][i] - p.e0[2];
		float t = std::floor((a * p.d[0] + b * p.d[1] + c * p.d[2]) * p.inv + 0.5f); t = t < 0 ? 0 : t > 15 ? 15 : t; t *= 1.0f / 15.0f;
		a -= p.d[0] * t; b -= p.d[1] * t; c -= p.d[2] * t; sum += a * a + b * b + c * c;
	}
	return sum;
}
struct Tally { double sq = 0, texels = 0; double bits = 0; long kept = 0, copied = 0, lent = 0, own = 0; int most = 0; };

static void level(const uint8_t *in, uint8_t *out, int blocks, int wide, float lambda, float cap, Tally &tally) {
	static thread_local std::vector<uint8_t> seen; seen.assign(size_t(blocks) * 64, 0);
	std::vector<double> count(256, 0.5); double total = 128;
	for (int i = 0; i < std::min(blocks, 4096); i++) { const uint8_t *b = in + size_t(i) * (blocks > 4096 ? blocks / 4096 : 1) * 16; for (int k = 0; k < 16; k++) { count[b[k]] += 0.25; total += 0.25; } }
	float cost[256]; auto recount = [&] { for (int k = 0; k < 256; k++) cost[k] = std::min(11.0f, std::max(1.0f, float(-std::log2(count[k] / total)))); }; recount();
	const int LENT = 384; std::vector<Pair> lent; lent.reserve(LENT + 1); int last = 0;
	auto far = [&](int d) { return d == last ? 9.0f : 11.0f + std::log2(float(d) * 16.0f); };
	for (int n = 0; n < blocks; n++) {
		const uint8_t *was = in + size_t(n) * 16; uint8_t *now = out + size_t(n) * 16; uint8_t (*mine)[4] = reinterpret_cast<uint8_t (*)[4]>(&seen[size_t(n) * 64]);
		uint8_t P[16][4]; decode(was, P);
		float px[3][16], mean[3] = {0, 0, 0}; bool opaque = true;
		for (int i = 0; i < 16; i++) { for (int c = 0; c < 3; c++) { px[c][i] = P[i][c]; mean[c] += px[c][i] / 16; } opaque &= P[i][3] == 255; }
		float busy = 0; for (int c = 0; c < 3; c++) for (int i = 0; i < 16; i++) busy += (px[c][i] - mean[c]) * (px[c][i] - mean[c]);
		busy = std::sqrt(busy / 48); float calm = std::min(1.0f, std::max(0.12f, busy / 4.0f)), hides = std::max(1.0f, busy / HIDES), lam = lambda * calm * hides, most = cap * cap * 48 * calm * hides * hides;
		float best = 0; for (int k = 0; k < 16; k++) best += cost[was[k]]; best *= lam;
		int kind = 0, from = 0; uint8_t made[16]; memcpy(made, was, 16); float err = 0;
		// all of an earlier block: those just before, and those above
		auto copy = [&](int j) {
			const uint8_t *s = &seen[size_t(j) * 64]; int sum = 0; const uint8_t *q = &P[0][0];
			for (int k = 0; k < 64; k++) { int d = int(s[k]) - int(q[k]); sum += d * d; }
			if (sum > most) return; float J = sum + lam * far(n - j);
			if (J < best) { best = J; kind = 1; from = j; err = sum; }
		};
		for (int j = std::max(0, n - 384); j < n; j++) copy(j);
		for (int row = 1; row <= 6; row++) for (int k = -24; k <= 24; k++) { int j = n - row * wide + k; if (j >= 0 && j < n - 384) copy(j); }
		if (kind == 1) memcpy(made, out + size_t(from) * 16, 16);
		if (opaque) {
			struct Try { float J; int which; }; Try top[TOPS]; int tops = 0;
			auto offer = [&](float J, int which) { int k = tops; if (tops < TOPS) tops++; else { k = TOPS - 1; if (top[k].J <= J) return; } top[k] = {J, which}; while (k > 0 && top[k].J < top[k - 1].J) { std::swap(top[k], top[k - 1]); k--; } };
						float room = std::min(best, most + lam * 80);
			for (int k = 0; k < int(lent.size()); k++) { float D = quick(lent[k], px); if (D > most) continue; float J = D + lam * (far(n - lent[k].at) + 24); if (J < room) offer(J, k); }
			// its own end colours: the axis of the block, twice made better
			Pair own[4]; int owns = 0;
			{
				float cov[6] = {0, 0, 0, 0, 0, 0};
				for (int i = 0; i < 16; i++) { float a = px[0][i] - mean[0], b = px[1][i] - mean[1], c = px[2][i] - mean[2]; cov[0] += a * a; cov[1] += a * b; cov[2] += a * c; cov[3] += b * b; cov[4] += b * c; cov[5] += c * c; }
				float ax[3] = {1, 1, 1}; if (cov[0] + cov[3] + cov[5] > 0) for (int it = 0; it < 6; it++) { float x = cov[0] * ax[0] + cov[1] * ax[1] + cov[2] * ax[2], y = cov[1] * ax[0] + cov[3] * ax[1] + cov[4] * ax[2], z = cov[2] * ax[0] + cov[4] * ax[1] + cov[5] * ax[2]; float l = std::max(std::fabs(x), std::max(std::fabs(y), std::fabs(z))); if (l < 1e-9f) break; ax[0] = x / l; ax[1] = y / l; ax[2] = z / l; }
				float l2 = ax[0] * ax[0] + ax[1] * ax[1] + ax[2] * ax[2], lo = 1e9f, hi = -1e9f;
				for (int i = 0; i < 16; i++) { float t = ((px[0][i] - mean[0]) * ax[0] + (px[1][i] - mean[1]) * ax[1] + (px[2][i] - mean[2]) * ax[2]) / l2; lo = std::min(lo, t); hi = std::max(hi, t); }
				float a[3], b[3]; for (int c = 0; c < 3; c++) { a[c] = mean[c] + ax[c] * lo; b[c] = mean[c] + ax[c] * hi; }
				for (int it = 0; it < 2; it++) {
					float d[3] = {b[0] - a[0], b[1] - a[1], b[2] - a[2]}, len = d[0] * d[0] + d[1] * d[1] + d[2] * d[2]; if (len < 1) break;
					float aa = 0, ab = 0, bb = 0, ap[3] = {0, 0, 0}, bp[3] = {0, 0, 0};
					for (int i = 0; i < 16; i++) { float t = 0; for (int c = 0; c < 3; c++) t += (px[c][i] - a[c]) * d[c]; t = std::floor(t / len * 15 + 0.5f); t = std::min(15.0f, std::max(0.0f, t)) / 15; float u = 1 - t; aa += u * u; ab += u * t; bb += t * t; for (int c = 0; c < 3; c++) { ap[c] += u * px[c][i]; bp[c] += t * px[c][i]; } }
					float det = aa * bb - ab * ab; if (std::fabs(det) < 1e-4f) break;
					for (int c = 0; c < 3; c++) { a[c] = std::min(255.0f, std::max(0.0f, (ap[c] * bb - bp[c] * ab) / det)); b[c] = std::min(255.0f, std::max(0.0f, (bp[c] * aa - ap[c] * ab) / det)); }
				}
				int qa[3], qb[3]; for (int c = 0; c < 3; c++) { qa[c] = std::min(127, std::max(0, int(std::floor((a[c] - 1) / 2 + 0.5f)))); qb[c] = std::min(127, std::max(0, int(std::floor((b[c] - 1) / 2 + 0.5f)))); }
				own[owns++] = pair_of(qa, qb, n); own[owns++] = pair_of(qb, qa, n);
			}
			for (int k = -owns; k < tops; k++) {
				const Pair &p = k < 0 ? own[k + owns] : lent[top[k].which];
				float E[16][16]; for (int s = 0; s < 16; s++) { int v[3]; for (int c = 0; c < 3; c++) v[c] = ((64 - W4[s]) * p.e0i[c] + W4[s] * p.e1i[c] + 32) >> 6; for (int i = 0; i < 16; i++) { float x = px[0][i] - v[0], y = px[1][i] - v[1], z = px[2][i] - v[2]; E[i][s] = x * x + y * y + z * z; } }
				float bits = 0, D = 0; if (k < 0) for (int j = 0; j < 8; j++) bits += cost[p.bytes[j]]; else bits = far(n - p.at);
				uint8_t half[8]; bool good = true;
				for (int j = 0; j < 8 && good; j++) {
					float low = 1e30f; int take = 0; const float *x = E[j * 2], *y = E[j * 2 + 1];
					for (int t = 0; t < 16; t++) for (int s = 0; s < (j == 0 ? 8 : 16); s++) { int byte = j == 0 ? 1 | s << 1 | t << 4 : s | t << 4; float J = x[s] + y[t] + lam * cost[byte]; if (J < low) { low = J; take = byte; } }
					half[j] = uint8_t(take); int s = j == 0 ? take >> 1 & 7 : take & 15, t = take >> 4; D += x[s] + y[t]; bits += cost[take]; good = D <= most;
				}
				if (!good) continue; float J = D + lam * bits;
				if (J < best) { best = J; kind = k < 0 ? 3 : 2; err = D; memcpy(made, p.bytes, 8); memcpy(made + 8, half, 8); from = k < 0 ? n : p.at; }
			}
		}
		memcpy(now, made, 16); decode(now, mine);
		if (kind == 0) { tally.kept++; for (int k = 0; k < 16; k++) { count[now[k]] += 1; total += 1; } }
		else if (kind == 1) { tally.copied++; last = n - from; }
		else { if (kind == 2) { tally.lent++; last = n - from; } else { tally.own++; for (int k = 0; k < 8; k++) { count[now[k]] += 1; total += 1; } } for (int k = 8; k < 16; k++) { count[now[k]] += 1; total += 1; } }
		tally.bits += lam > 0 ? (best - err) / lam : 128;
		int sum = 0; for (int i = 0; i < 16; i++) for (int c = 0; c < 4; c++) { int d = std::abs(int(mine[i][c]) - int(P[i][c])); sum += d * d; tally.most = std::max(tally.most, d); }
		tally.sq += sum; tally.texels += 16;
		if ((now[0] & 127) == 64) {			// mode 6: its ends can be lent from now on
			uint64_t v; memcpy(&v, now, 8); int a[3], b[3], s = 7; for (int c = 0; c < 3; c++) { a[c] = v >> s & 127; s += 7; b[c] = v >> s & 127; s += 7; }
			Pair p = pair_of(a, b, n);
			if (memcmp(p.bytes, now, 8) == 0 && (now[8] & 1)) {
				auto had = std::find_if(lent.begin(), lent.end(), [&](const Pair &q) { return memcmp(q.bytes, now, 8) == 0; });
				if (had != lent.end()) lent.erase(had); else if (int(lent.size()) >= LENT) lent.pop_back();
				lent.insert(lent.begin(), p);
			}
		}
		if (n % 128 == 127) { if (total > 60000) { total = 0; for (auto &c : count) { c *= 0.5; total += c; } } recount(); }
	}
}

int main(int argc, char **argv) {
	if (argc > 3) HIDES = float(atof(argv[3]));
	std::vector<std::string> lines; { std::ifstream list(argv[1]); std::string l; while (std::getline(list, l)) if (!l.empty()) lines.push_back(l); }
	std::atomic<size_t> next{0}; std::vector<std::thread> crew; std::vector<std::string> said(lines.size());
	for (int t = 0; t < atoi(argv[2]); t++) crew.emplace_back([&] {
		for (size_t i; (i = next++) < lines.size();) {
			std::istringstream s(lines[i]); std::string in, out; int w, h, levels; float lambda, cap; s >> in >> out >> w >> h >> levels >> lambda >> cap;
			std::ifstream f(in, std::ios::binary); std::vector<uint8_t> a((std::istreambuf_iterator<char>(f)), {}), b(a.size()); size_t at = 0; Tally tally;
			for (int l = 0; l < levels; l++) { int bw = (std::max(1, w >> l) + 3) / 4, bh = (std::max(1, h >> l) + 3) / 4; size_t many = size_t(bw) * bh * 16; if (at + many > a.size()) break; level(&a[at], &b[at], bw * bh, bw, lambda, cap, tally); at += many; }
			if (at != a.size()) { printf("BAD SIZE %s %zu %zu\n", in.c_str(), at, a.size()); continue; }
			if (out != "-") { std::ofstream o(out, std::ios::binary); o.write(reinterpret_cast<char *>(b.data()), b.size()); }
			double all = double(tally.kept + tally.copied + tally.lent + tally.own);
			printf("%s rms %.3f most %d est %.2f bits/texel; kept %.0f%% copied %.0f%% lent %.0f%% own %.0f%%\n", in.c_str(), std::sqrt(tally.sq / tally.texels / 3), tally.most, tally.bits / all / 16, tally.kept / all * 100, tally.copied / all * 100, tally.lent / all * 100, tally.own / all * 100); fflush(stdout);
		}
	});
	for (auto &c : crew) c.join();
}
