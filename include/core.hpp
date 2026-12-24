#pragma once
#include <cstddef>
#include <cstdint>
#include <cstring>
namespace gp {
constexpr int MAX_PLAYERS=8, IMAGE_BYTES=20480;
inline uint16_t read16(const uint8_t* p) { return uint16_t(p[0]) | uint16_t(p[1]) << 8; }
inline uint32_t read32(const uint8_t* p) { return uint32_t(read16(p)) | uint32_t(read16(p + 2)) << 16; }
inline void write16(uint8_t* p, uint16_t v) { p[0] = uint8_t(v); p[1] = uint8_t(v >> 8); }
inline void write32(uint8_t* p, uint32_t v) { write16(p, uint16_t(v)); write16(p + 2, uint16_t(v >> 16)); }
uint32_t crc32(const uint8_t* p, size_t n);
}
