// Chakkar world core: city data, terrain, road graph and chunk meshes. Everything heavy the game does with the map happens here.
#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/image.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/array.hpp>
#include <vector>
#include <unordered_map>
#include <string>
#include <cmath>
#include <cstdint>

struct Rng { uint32_t s; explicit Rng(uint32_t a) : s(a * 2654435761u + 77u) {} float f() { s += 0x6D2B79F5u; uint32_t t = s; t = (t ^ (t >> 15)) * (t | 1u); t ^= t + (t ^ (t >> 7)) * (t | 61u); return float((t ^ (t >> 14)) >> 8) / 16777216.f; } };
struct P2 { float x, z; };
struct Edge {
	int city = -1, rank = 4, a = -1, b = -1, name = 0; float w = 6, len = 0, sw = 2;
	bool ow = false, br = false, drive = true, pv = false, hw = false, via = false, sea = false;
	std::vector<P2> p; std::vector<float> h, cum;
};
struct Node { float x = 0, z = 0, y = 0; std::vector<int> e; };
struct Building { float h, y, top, cx, cz; int type; std::vector<P2> p; };
struct Wall { float x0, z0, x1, z1; };
struct City {
	std::string id; float x = 0, z = 0, R = 1900, ext = 0; bool pk = false, wild = false; float palm = 0, fir = 0, glass = 0;
	int base = 0; // 0 dirt, 1 grass, 2 mountain, 3 sand, 4 paved
	std::vector<int> walls; int npal = 5; bool left = true;
	int tn = 0; std::vector<float> H; // terrain, tn x tn over +-ext
	int ms = 2048; float me = 0; std::vector<uint8_t> mask; // rgb: water, green, plaza
	std::vector<std::vector<P2>> water; std::vector<P2> trees; std::vector<P2> clearp; std::vector<float> clearr;
	std::vector<Building> b; bool pitched = false;
	int edge0 = 0, edge1 = 0;
};
struct Geo {
	std::vector<godot::Vector3> v, n; std::vector<godot::Vector2> uv, uv2; std::vector<godot::Color> c; std::vector<int> i; bool col = false;
	int add(float x, float y, float z, float nx, float ny, float nz, float u, float w, float a = 0, float b = 0) { v.push_back({x, y, z}); n.push_back({nx, ny, nz}); uv.push_back({u, w}); uv2.push_back({a, b}); return int(v.size()) - 1; }
	void tri(int a, int b, int d) { i.push_back(a); i.push_back(d); i.push_back(b); }
	void quad(int a, int b, int d, int e) { tri(a, b, d); tri(a, d, e); }
	godot::Array arrays() const;
};
struct RoadHit { int e = -1, i = 0; float t = 0, d = 0, s = 1e9f, y = 0; };

class WorldCore : public godot::RefCounted {
	GDCLASS(WorldCore, godot::RefCounted)
	std::vector<City> cities; std::vector<Edge> edges; std::vector<Node> nodes;
	static constexpr float RG = 24.f, WG = 16.f;
	std::unordered_map<uint64_t, std::vector<std::pair<int, int>>> rgrid; std::unordered_map<uint64_t, std::vector<Wall>> wgrid;
	std::unordered_map<uint64_t, std::vector<int>> chunkE, chunkB, chunkN, chunkT;
	float C = 256.f;
	static uint64_t key(int a, int b) { return (uint64_t(uint32_t(a)) << 32) | uint32_t(b); }
	static uint64_t kf(float x, float z, float s) { return key(int(std::floor(x / s)), int(std::floor(z / s))); }
	int node_at(float x, float z, float y);
	void index_edge(int id);
	void wall(float x0, float z0, float x1, float z1);
	bool in_road(float x, float z, float m, int skip = -1, bool joined = false) const;
	RoadHit road(float x, float z) const;
	bool near_wall(float x, float z, float r) const;
	float base_height(float x, float z) const; float land(float x, float z) const; float ground(float x, float z, bool cut) const;
	float sea_sd(float x, float z) const; const City *city_in(float x, float z, float m) const; float maskv(const City &c, float x, float z, int ch) const;
	void along(const Edge &e, float s, float &x, float &y, float &z, float &dx, float &dz) const;
	void box(Geo &g, float x, float y, float z, float ux, float uz, float l, float w, float h) const;
	void paint(City &c, const godot::Array &polys, int ch);
	void build_roads(int cx, int cz, godot::Dictionary &out, bool full); void build_buildings(int cx, int cz, godot::Dictionary &out, bool full); void build_ground(int cx, int cz, godot::Dictionary &out, int step); void scatter(int cx, int cz, godot::Dictionary &out);
	void villages();
protected:
	static void _bind_methods();
public:
	void set_layout(const godot::PackedFloat32Array &a);
	int add_city(const godot::String &id, const godot::Dictionary &data, const godot::Dictionary &def, const godot::PackedByteArray &terrain);
	godot::Dictionary add_highway(int ca, int cb, float w, float sea_y, int seed);
	void finalize();
	godot::Dictionary build_chunk(int cx, int cz, bool full);
	godot::Array horizon(float step, float half);
	float height(float x, float z) const;
	godot::Dictionary surface(float x, float z) const;
	int city_at(float x, float z, float m) const;
	godot::Ref<godot::Image> mask_image(int c) const;
	godot::Dictionary edge_info(int e) const;
	godot::PackedFloat32Array edge_at(int e, float s) const;
	godot::PackedInt32Array node_edges(int n) const;
	godot::PackedInt32Array edges_near(float x, float z, float r0, float r1, int max_rank) const;
	godot::Dictionary spot(float x, float z, int max_rank, float min_w) const;
	godot::PackedVector3Array route(float x0, float z0, float x1, float z1) const;
	godot::PackedFloat32Array minimap(float x, float z, float r) const;
	bool blocked(float x, float z, float r) const;
	bool clear_line(float ax, float az, float bx, float bz) const;
	float water_at(float x, float z) const;
	float mask_ext(int c) const { return cities[c].me; }
	godot::PackedVector3Array triangles(const godot::PackedVector3Array &v, const godot::PackedInt32Array &i, int count) const;
	godot::PackedVector3Array height_triangles(const godot::PackedFloat32Array &h, float x0, float z0) const;
	int edge_count() const { return int(edges.size()); }
	std::vector<float> isl; // islands: x,z,R
};
