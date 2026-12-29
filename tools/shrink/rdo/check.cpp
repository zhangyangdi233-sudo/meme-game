// check IN OUT   unpacks a BC7 file with the recoder's own reader, for a comparison with another one
#define main unused_main
#include "rdo.cpp"
#undef main
int main(int, char **v) { std::ifstream f(v[1], std::ios::binary); std::vector<uint8_t> a((std::istreambuf_iterator<char>(f)), {}); std::vector<uint8_t> o(a.size() * 4); for (size_t i = 0; i < a.size() / 16; i++) { uint8_t p[16][4]; decode(&a[i * 16], p); memcpy(&o[i * 64], p, 64); } std::ofstream g(v[2], std::ios::binary); g.write((char *)o.data(), o.size()); }
