#ifndef HOKUSAI_POCKET_BACKEND
#define HOKUSAI_POCKET_BACKEND

#include "backend.h"
#if defined(HP_VOICE)
#include "voice/voice.h"
#include "voice/speech.h"
#endif 

static int keys[110] = {
  0, 39, 44, 45, 46, 47, 48,
  49, 50, 51, 52, 53, 54, 55, 56, 57, 59, 61,
  65, 66, 67, 68, 69, 70, 71, 72, 73,
  74, 75, 76, 77, 78, 79, 80, 81,
  82, 83, 84, 85, 86, 87, 88, 89, 90, 91,
  92, 93, 96, 32, 256, 257, 258, 259,
  260, 261, 262, 263, 264, 265, 266,
  267, 268, 269, 280, 281, 282, 283, 284,
  290, 291, 292, 293, 294, 295, 296, 297,
  298, 299, 300, 301, 340, 341, 342, 343,
  344, 345, 346, 347, 348, 320, 321, 322, 323,
  324, 325, 326, 327, 328, 329, 330, 331,
  332, 333, 334, 335, 336, 4, 5, 24, 25
};

static char* key_codes[110] = {
  "null", "apostrophe", "comma", "minus", "period",
  "slash", "zero", "one", "two", "three", "four",
  "five", "six", "seven", "eight", "nine", "semicolon", 
  "equal", "a", "b", "c", "d", "e", "f", "g", "h", 
  "i", "j", "k", "l", "m", "n", "o", "p", "q", "r", 
  "s", "t", "u", "v", "w", "x", "y", "z", "left_bracket", 
  "backslash", "right_bracket", "grave", "space", "escape", 
  "enter", "tab", "backspace", "insert", "delete", "right", 
  "left", "down", "up", "page_up", "page_down", "home", "end", 
  "caps_lock", "scroll_lock", "num_lock", "print_screen", "pause", 
  "f1", "f2", "f3", "f4", "f5", "f6", "f7", "f8", 
  "f9", "f10", "f11", "f12", "left_shift", "left_control", 
  "left_alt", "left_super", "right_shift", "right_control", "right_alt", 
  "right_super", "kb_menu", "kp_0", "kp_1", "kp_2", "kp_3", 
  "kp_4", "kp_5", "kp_6", "kp_7", "kp_8", "kp_9", "kp_decimal", 
  "kp_divide", "kp_multiply", "kp_subtract", "kp_add", "kp_enter", 
  "kp_equal", "back", "menu", "volume_up", "volume_down"
};


static bool was_touching = false;
static mrb_sym hp_sym_x, hp_sym_y, hp_sym_width, hp_sym_height;
static mrb_sym hp_sym_color, hp_sym_red, hp_sym_blue, hp_sym_green, hp_sym_alpha;
static mrb_sym hp_sym_outline, hp_sym_padding, hp_sym_top, hp_sym_right, hp_sym_bottom, hp_sym_left;
static mrb_sym hp_sym_font, hp_sym_fonts, hp_sym_value, hp_sym_content, hp_sym_size, hp_sym_active;
static mrb_sym hp_sym_ex, hp_sym_ey, hp_sym_type, hp_sym_coords;
static mrb_sym hp_sym_linear, hp_sym_bezier, hp_sym_catmullrom, hp_sym_bspline;
static mrb_sym hp_key_syms[110];
static struct RClass* hp_hokusai_mod;

static Vector2* hp_poly_buf = NULL;
static mrb_int hp_poly_cap = 0;

static Vector2* hp_poly_reserve(mrb_state* mrb, mrb_int n)
{
  if (n > hp_poly_cap) {
    mrb_int cap = hp_poly_cap ? hp_poly_cap : 64;
    while (cap < n) cap *= 2;
    Vector2* buf = mrb_realloc(mrb, hp_poly_buf, sizeof(Vector2) * cap);
    hp_poly_buf = buf;
    hp_poly_cap = cap;
  }
  return hp_poly_buf;
}

static mrb_value hp_resolve_font(mrb_state* mrb, mrb_value font)
{
  if (!mrb_nil_p(font) && mrb_respond_to(mrb, font, hp_sym_value))
  {
    font = mrb_funcall_argv(mrb, font, hp_sym_value, 0, NULL);
    hp_handle_error(mrb);
  }

  return font;
}

void hp_init_syms(mrb_state* mrb)
{
  hp_sym_x = mrb_intern_lit(mrb, "x");
  hp_sym_y = mrb_intern_lit(mrb, "y");
  hp_sym_ex = mrb_intern_lit(mrb, "ex");
  hp_sym_ey = mrb_intern_lit(mrb, "ey");
  hp_sym_coords = mrb_intern_lit(mrb, "coords");
  hp_sym_width = mrb_intern_lit(mrb, "width");
  hp_sym_height = mrb_intern_lit(mrb, "height");
  hp_sym_color = mrb_intern_lit(mrb, "color");
  hp_sym_red = mrb_intern_lit(mrb, "red");
  hp_sym_blue = mrb_intern_lit(mrb, "blue");
  hp_sym_green = mrb_intern_lit(mrb, "green");
  hp_sym_alpha = mrb_intern_lit(mrb, "alpha");
  hp_sym_top = mrb_intern_lit(mrb, "top");
  hp_sym_right = mrb_intern_lit(mrb, "right");
  hp_sym_bottom = mrb_intern_lit(mrb, "bottom");
  hp_sym_left = mrb_intern_lit(mrb, "left");
  hp_sym_outline = mrb_intern_lit(mrb, "outline");
  hp_sym_padding = mrb_intern_lit(mrb, "padding");
  hp_sym_linear = mrb_intern_lit(mrb, "linear");
  hp_sym_bezier = mrb_intern_lit(mrb, "bezier");
  hp_sym_catmullrom = mrb_intern_lit(mrb, "catmull");
  hp_sym_bspline = mrb_intern_lit(mrb, "bspline");

  hp_sym_font = mrb_intern_lit(mrb, "font");
  hp_sym_fonts = mrb_intern_lit(mrb, "fonts");
  hp_sym_value = mrb_intern_lit(mrb, "value");
  hp_sym_content = mrb_intern_lit(mrb, "content");
  hp_sym_size = mrb_intern_lit(mrb, "size");
  hp_sym_active = mrb_intern_lit(mrb, "active");
  hp_hokusai_mod = mrb_module_get(mrb, "Hokusai");

  for (int i = 0; i < 110; i++)
  { 
    hp_key_syms[i] = mrb_intern_cstr(mrb, key_codes[i]); 
  }
}

static inline float hp_float(mrb_state* mrb, mrb_value v)
{
  return (float)mrb_as_float(mrb, v);
}

uint64_t char_cache_hash(const void* item, uint64_t seed0, uint64_t seed1)
{
	measure_cache* cache = (measure_cache*) item;
	return hashmap_sip(&(cache->letter), 1, seed0, seed1);
}

int char_cache_compare(const void* a, const void* b, void* udata)
{
  const measure_cache* prop_a = (measure_cache*) a;
	const measure_cache* prop_b = (measure_cache*) b;
	return prop_a->letter > prop_b->letter;
}

void font_free(font_cache* font)
{
  free(font->key);
}


int font_compare(const void* a, const void* b, void* udata)
{
	const font_cache* prop_a = (font_cache*) a;
	const font_cache* prop_b = (font_cache*) b;
	return strcmp(prop_a->key, prop_b->key);
}

uint64_t font_hash(const void* item, uint64_t seed0, uint64_t seed1)
{
	font_cache* font = (font_cache*) item;
	return hashmap_sip(font->key, strlen(font->key), seed0, seed1);
}

void texture_free(void* payload)
{
  texture_cache* texture = (texture_cache*)payload;
  free(texture->key);
}

int texture_compare(const void* a, const void* b, void* udata)
{
	const texture_cache* prop_a = (texture_cache*) a;
	const texture_cache* prop_b = (texture_cache*) b;
	return strcmp(prop_a->key, prop_b->key);
}

uint64_t texture_hash(const void* item, uint64_t seed0, uint64_t seed1)
{
	texture_cache* texture = (texture_cache*) item;
	return hashmap_sip(texture->key, strlen(texture->key), seed0, seed1);
}

void shader_free(void* payload)
{
  shader_cache* shader = (shader_cache*)payload;
  UnloadShader(shader->payload);
  free(shader->key);
}

int shader_compare(const void* a, const void* b, void* udata)
{
	const shader_cache* prop_a = (shader_cache*) a;
	const shader_cache* prop_b = (shader_cache*) b;
	return strcmp(prop_a->key, prop_b->key);
}

uint64_t shader_hash(const void* item, uint64_t seed0, uint64_t seed1)
{
	shader_cache* shader = (shader_cache*) item;
	return hashmap_sip(shader->key, strlen(shader->key), seed0, seed1);
}

Color raylib_color(mrb_state* mrb, mrb_value command, char* type)
{
  if (type == NULL) type = "color";
  mrb_value color = mrb_funcall_argv(mrb, command, mrb_intern_cstr(mrb, type), 0, NULL);
  int red = mrb_int(mrb, mrb_funcall_argv(mrb, color, hp_sym_red, 0, NULL));
  int blue = mrb_int(mrb, mrb_funcall_argv(mrb, color, hp_sym_blue, 0, NULL));
  int green = mrb_int(mrb, mrb_funcall_argv(mrb, color, hp_sym_green, 0, NULL));
  mrb_value alphad = mrb_funcall_argv(mrb, color, hp_sym_alpha, 0, NULL);
  int alpha;
  if (mrb_nil_p(alphad)){
    alpha = 255;
  }
  else
  {
    alpha = mrb_int(mrb,alphad);
  }

  Color rcolor = {.r=red, .g=green, .b=blue, .a=alpha};
  return rcolor;
}

static bool hp_running = true;
static int hp_current_scissor[5] = {0, 0, 0, 0, 0};

bool inside_scissor(float x, float y, float h)
{
  if (hp_current_scissor[4] == 0) return true;
  return y + h >= hp_current_scissor[1] && y <= hp_current_scissor[1] + hp_current_scissor[3];
}

bool inside_scissori(int x, int y, int h)
{
  if (hp_current_scissor[4] == 0)
  {
    return true;
  }

  return y + h >= hp_current_scissor[1] && y <= hp_current_scissor[1] + hp_current_scissor[3];
}

mrb_value on_draw_circle(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);
  float x = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL));
  // hp_handle_error(mrb);

  float y = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL));
  // hp_handle_error(mrb);

  float radius = mrb_float(mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "radius"), 0, NULL));
  hp_handle_error(mrb);

  if (!inside_scissor(x, y, radius)) return mrb_nil_value();
  
  Color rcolor = raylib_color(mrb, command, "color");
  DrawCircle(x, y, radius, rcolor);
  return mrb_nil_value();
}

mrb_value on_draw_line(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);
  float x = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL));
  float y = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL));
  float ex = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_ex, 0, NULL));
  float ey = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_ey, 0, NULL));
  float width = hp_float(mrb, mrb_funcall_argv(mrb, command, hp_sym_width, 0, NULL));
  Color rcolor = raylib_color(mrb, command, "color");

  DrawLineEx((Vector2){x, y}, (Vector2){ex,ey}, width, rcolor);
  return mrb_nil_value();
}


mrb_value on_draw_polyline(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);

  mrb_value coords = mrb_funcall_argv(mrb, command, hp_sym_coords, 0, NULL);
  mrb_int n = RARRAY_LEN(coords);
  if (n < 2) return mrb_nil_value();

  Vector2* pts = hp_poly_reserve(mrb, n);
  for (mrb_int i = 0; i < n; i++) {
    mrb_value pt = mrb_ary_ref(mrb, coords, i);
    pts[i].x = (float)mrb_as_float(mrb, mrb_ary_ref(mrb, pt, 0));
    pts[i].y = (float)mrb_as_float(mrb, mrb_ary_ref(mrb, pt, 1));
  }

  float width = (float)mrb_as_float(mrb, mrb_funcall_argv(mrb, command, hp_sym_width, 0, NULL));
  Color color = raylib_color(mrb, command, "color");
  mrb_sym type = mrb_symbol(mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "type"), 0, NULL));

  if (type == hp_sym_linear)          DrawSplineLinear(pts, (int)n, width, color);
  else if (type == hp_sym_bezier)     DrawSplineBezierCubic(pts, (int)n, width, color);
  else if (type == hp_sym_bspline)    DrawSplineBasis(pts, (int)n, width, color);
  else if (type == hp_sym_catmullrom) DrawSplineCatmullRom(pts, (int)n, width, color);

  return mrb_nil_value();
}

mrb_value on_draw_rect(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);
  mrb_value boundary = mrb_funcall(mrb, command, "background_boundary", 0, NULL);

  int x = mrb_int(mrb, mrb_ary_entry(boundary, 0));
  int y = mrb_int(mrb, mrb_ary_entry(boundary, 1));
  int w = mrb_int(mrb, mrb_ary_entry(boundary, 2));
  int h = mrb_int(mrb, mrb_ary_entry(boundary, 3));

  // int x = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, boundary, mrb_intern_lit(mrb, "x"), 0, NULL)));
  hp_handle_error(mrb);

  // // int y = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, boundary, mrb_intern_lit(mrb, "y"), 0, NULL)));
  // hp_handle_error(mrb);

  // // int w = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, boundary, mrb_intern_lit(mrb, "width"), 0, NULL)));
  // hp_handle_error(mrb);

  // // int h = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, boundary, mrb_intern_lit(mrb, "height"), 0, NULL)));
  // hp_handle_error(mrb);

  float rounding = mrb_float(mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "rounding"), 0, NULL));
  // hp_handle_error(mrb);

  bool has_outline = mrb_bool(mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "outline?"), 0, NULL));
  // hp_handle_error(mrb);

  if (!inside_scissori(x, y, h)) return mrb_nil_value();

  Color rcolor = raylib_color(mrb, command, "color");
  Rectangle rect = {x, y, w, h};

  bool drew_fill = false;

  if (has_outline)
  {
    bool outline_uniform = mrb_bool(mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "outline_uniform?"), 0, NULL));
    mrb_value outline = mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "outline"), 0, NULL);
    Color outline_color = raylib_color(mrb, command, "outline_color");

    if (outline_uniform && outline_color.a > 0 && rounding > 0.0)
    {
      float t = mrb_float(mrb_funcall_argv(mrb, outline, hp_sym_top, 0, NULL));

      if (rcolor.a == 0)
      {
        // transparent fill: draw only the ring
        DrawRectangleRoundedLinesEx(rect, rounding, 50, t, outline_color);
      }
      else
      {
        float short_side = w < h ? w : h;
        float radius = rounding * short_side / 2.0f;
        float inner_w = w - t * 2.0f;
        float inner_h = h - t * 2.0f;
        float inner_short = inner_w < inner_h ? inner_w : inner_h;
        float inner_radius = radius - t > 0.0f ? radius - t : 0.0f;
        float inner_rounding = inner_short > 0.0f ? (inner_radius * 2.0f / inner_short) : 0.0f;

        DrawRectangleRounded(rect, rounding, 50, outline_color);
        DrawRectangleRounded((Rectangle){x + t, y + t, inner_w, inner_h}, inner_rounding, 50, rcolor);
      }
      drew_fill = true;
    }
    else if (outline_color.a > 0)
    {
      if (rounding > 0.0) DrawRectangleRounded(rect, rounding, 50, rcolor);
      else DrawRectangle(x, y, w, h, rcolor);
      drew_fill = true;

      float top = mrb_float(mrb_funcall_argv(mrb, outline, hp_sym_top, 0, NULL));
      float right = mrb_float(mrb_funcall_argv(mrb, outline, hp_sym_right, 0, NULL));
      float bottom = mrb_float(mrb_funcall_argv(mrb, outline, hp_sym_bottom, 0, NULL));
      float left = mrb_float(mrb_funcall_argv(mrb, outline, hp_sym_left, 0, NULL));

      if (outline_uniform)
      {
        DrawRectangleLinesEx(rect, top, outline_color);
      }
      else
      {
        if (top > 0)    DrawLineEx((Vector2){x, y}, (Vector2){x + w, y}, top, outline_color);
        if (left > 0)   DrawLineEx((Vector2){x, y}, (Vector2){x, y + h}, left, outline_color);
        if (right > 0)  DrawLineEx((Vector2){x + w, y}, (Vector2){x + w, y + h}, right, outline_color);
        if (bottom > 0) DrawLineEx((Vector2){x, y + h}, (Vector2){x + w, y + h}, bottom, outline_color);
      }
    }
  }

  if (!drew_fill)
  {
    if (rounding > 0.0) DrawRectangleRounded(rect, rounding, 50, rcolor);
    else DrawRectangle(x, y, w, h, rcolor);
  }

  return mrb_nil_value();
}

mrb_value on_draw_text(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);
  
  mrb_value used;
  mrb_value font = mrb_funcall_argv(mrb, command, hp_sym_font, 0, NULL);
  if (mrb_nil_p(font))
  {  
    mrb_value fonts = mrb_funcall_argv(mrb, mrb_obj_value(hp_hokusai_mod), hp_sym_fonts, 0, NULL);
    mrb_value active = mrb_funcall_argv(mrb, fonts, hp_sym_active, 0, NULL);
    hp_handle_error(mrb);
    used = active;
  }
  else
  {
    used = font;
  }

  used = hp_resolve_font(mrb, used);
  hp_font_wrapper* wrapper = hp_font_get(mrb, used);
  
  int x = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL)));
  // hp_handle_error(mrb);

  int y = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL)));
  // hp_handle_error(mrb);

  const char* str = mrb_string_cstr(mrb, mrb_funcall_argv(mrb, command, hp_sym_content, 0, NULL));
  // hp_handle_error(mrb);

  int size = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_size, 0, NULL)));
  hp_handle_error(mrb);

  if (!inside_scissori(x, y, size)) {
    return mrb_nil_value();
  }

  Color rcolor = raylib_color(mrb, command, "color");
  Vector2 vec2 = {x, y};

  DrawTextEx(wrapper->font, str, vec2, size, hp_font_spacing(size, wrapper), rcolor);
  return mrb_nil_value();
}

mrb_value on_draw_scissor_begin(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);
  
  int x = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL)));
  // hp_handle_error(mrb);

  int y = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL)));
  // hp_handle_error(mrb);

  int width = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_width, 0, NULL)));
  // hp_handle_error(mrb);

  int height = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_height, 0, NULL)));
  hp_handle_error(mrb);

  BeginScissorMode(x, y, width, height);

  hp_current_scissor[0] = x;
  hp_current_scissor[1] = y;
  hp_current_scissor[2] = width;
  hp_current_scissor[3] = height;
  hp_current_scissor[4] = 1;

  return mrb_nil_value();
}

mrb_value on_draw_scissor_end(mrb_state* mrb, mrb_value self)
{
  EndScissorMode();

  hp_current_scissor[0] = 0;
  hp_current_scissor[1] = 0;
  hp_current_scissor[2] = 0;
  hp_current_scissor[3] = 0;
  hp_current_scissor[4] = 0;

  return mrb_nil_value();
}

mrb_value on_draw_image(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);
  
  Texture tex;
  
  mrb_value image = mrb_funcall(mrb, command, "image", 0, NULL);
  // hp_image_wrapper* wrapper = hp_image_get(mrb, image);

  mrb_value object_id = mrb_funcall(mrb, image, "object_id", 0, NULL);
  const char* oid = mrb_str_to_cstr(mrb, mrb_funcall(mrb, object_id, "to_s", 0, NULL));
  // hp_handle_error(mrb);

  int x = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL)));
  // hp_handle_error(mrb);

  int y = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL)));
  // hp_handle_error(mrb);

  int width = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_width, 0, NULL)));
  // hp_handle_error(mrb);

  int height = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, command, hp_sym_height, 0, NULL)));

  mrb_value slice = mrb_funcall(mrb, command, "slice", 0, NULL);

  hp_handle_error(mrb);

  if (!inside_scissori(x, y, height)) return mrb_nil_value();

  int len = strlen(oid) + 100;
  char hash[len];
  sprintf(hash, "%s-%d-%d", oid, width, height);
  const texture_cache* result = hashmap_get(textures, &(texture_cache){ .key=hash });
  if (result == NULL)
  {
    mrb_value copy = mrb_funcall(mrb, image, "copy", 0, NULL);
    hp_image_wrapper* iwrapper = hp_image_get(mrb, copy);
    if (mrb_nil_p(slice))
    {
      ImageResize(&(iwrapper->image), width, height);
    }
    Texture texture = LoadTextureFromImage(iwrapper->image);
    GenTextureMipmaps(&texture);
    hashmap_set(textures, &(texture_cache){.key=strdup(hash), .payload=texture });

    tex = texture;
  }
  else
  {
    tex = result->payload;
  }

  if (mrb_nil_p(slice))
  {
    DrawTexture(tex, x, y, WHITE);
  }
  else
  {
    int sx = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall(mrb, slice, "x", 0, NULL)));
    int sy = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall(mrb, slice, "y", 0, NULL)));
    int sw = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall(mrb, slice, "width", 0, NULL)));
    int sh = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall(mrb, slice, "height", 0, NULL)));

    DrawTextureRec(tex, (Rectangle){sx, sy, sw, sh}, (Vector2){x, y}, WHITE);

  }
  return mrb_nil_value();
}

int on_shader_texture_foreach(mrb_state* mrb, mrb_value key, mrb_value value, void* data)
{
  Shader shad = *((Shader*)data);
  const char* ckey = mrb_string_cstr(mrb, key);
  hp_texture_wrapper* wrapper = hp_texture_get(mrb, value);

  int location = GetShaderLocation(shad, ckey);
  SetShaderValueTexture(shad, location, wrapper->texture.texture);
  return 0;
}

int on_shader_uniform_foreach(mrb_state* mrb, mrb_value key, mrb_value value, void* data)
{
  Shader shad = *((Shader*)data);
  int type = mrb_int(mrb, mrb_ary_entry(value, 1));
  const char* ckey = mrb_string_cstr(mrb, key);
  int location = GetShaderLocation(shad, ckey);
  mrb_value vec = mrb_ary_entry(value, 0);
  hp_handle_error(mrb);

  if (type == 0)
  {
    // value 0 is a float
    float values = mrb_float(vec);
    SetShaderValue(shad, location, &values, type);
    return 0;
  }
  else if (type == 4)
  {
    // value 0 is an int
    int values = mrb_int(mrb, vec);
    SetShaderValue(shad, location, &values, type);
    return 0;
  }
  else if (type == 8)
  {
    mrb_raise(mrb, E_ARGUMENT_ERROR, "Sorry, cannot do uint at this time for shader.");
    return 1;
  }
  else
  {
    // value 0 is an array...
    int len = mrb_int(mrb, mrb_funcall_argv(mrb, vec, hp_sym_size, 0, NULL));

    if (type < 4)
    {
      // floats
      float values[len];
      for (int i=0; i<len; i++)
      {
        values[i] = mrb_float(mrb_ary_entry(vec, i));
      }

      SetShaderValue(shad, location, values, type);
    }
    else if (type < 8)
    {
      // ints
      int values[len];
      for (int i=0; i<len; i++)
      {
        values[i] = mrb_int(mrb, mrb_ary_entry(vec, i));
      }
      
      SetShaderValue(shad, location, values, type);
    }
    else
    {
      // uints
      mrb_raise(mrb, E_ARGUMENT_ERROR, "Sorry, cannot do uint at this time for shader.");
      return 1;
    }

    return 0;
  }
}

mrb_value on_draw_shader_begin(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);

  mrb_value fragment_shader = mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "fragment_shader"), 0, NULL);
  // hp_handle_error(mrb);

  mrb_value vertex_shader = mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "vertex_shader"), 0, NULL);
  // hp_handle_error(mrb);

  mrb_value uniforms = mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "uniforms"), 0, NULL);

  mrb_value textures = mrb_funcall(mrb, command, "textures", 0, NULL);
  hp_handle_error(mrb);

  Shader shad;
  int len = 0;
  char* fs = "";
  char* vs = "";
  char* f = NULL;
  char* v = NULL;

  if (!mrb_nil_p(fragment_shader))
  {
    fs = (char*)mrb_string_cstr(mrb, fragment_shader);
    f = fs;
    len += strlen(fs);
  }

  if (!mrb_nil_p(vertex_shader))
  {
    vs = (char*)mrb_string_cstr(mrb, vertex_shader);
    v = vs;
    len += strlen(vs);
  }

  char hash[len + 20];
  sprintf(hash, "%s-%s", fs, vs);
  
  const shader_cache* result = hashmap_get(shaders, &(shader_cache){ .key=hash });
  if (result == NULL)
  {
    Shader shader = LoadShaderFromMemory(v, f);
    hashmap_set(shaders, &(shader_cache){ .key=strdup(hash), .payload=shader});
    shad = shader;
  }
  else
  {
    shad = result->payload;
  }

  mrb_hash_foreach(mrb, RHASH(uniforms), on_shader_uniform_foreach, &shad);
  BeginShaderMode(shad);
  mrb_hash_foreach(mrb, RHASH(textures), on_shader_texture_foreach, &shad);

  return mrb_nil_value();
}

mrb_value on_draw_shader_end(mrb_state* mrb, mrb_value self)
{
  EndShaderMode();

  return mrb_nil_value();
}

mrb_value on_draw_rotation_begin(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);

  float x = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL));
  float y = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL));
  float degrees = mrb_float(mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb,"degrees"), 0, NULL));
  hp_handle_error(mrb);

  rlPushMatrix();
  rlTranslatef(x, y, 0);
  rlRotatef(degrees, 0, 0, 1);

  return mrb_nil_value();
}

mrb_value on_draw_rotation_end(mrb_state* mrb, mrb_value self)
{
  rlPopMatrix();
  return mrb_nil_value();
}

mrb_value on_draw_translation_begin(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);

  float x = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL));
  float y = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL));
  hp_handle_error(mrb);

  rlPushMatrix();
  rlTranslatef(x, y, 0);

  return mrb_nil_value();
}

mrb_value on_draw_translation_end(mrb_state* mrb, mrb_value self)
{
  rlPopMatrix();
  return mrb_nil_value();
}

mrb_value on_draw_scale_begin(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);

  float x = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL));
  float y = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL));

  rlPushMatrix();
  rlScalef(x, y, 0.0);
  
  return mrb_nil_value();
}

mrb_value on_draw_scale_end(mrb_state* mrb, mrb_value self)
{
  rlPopMatrix();
  return mrb_nil_value();
}

mrb_value on_draw_blend_mode_begin(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);
  
  mrb_value type = mrb_funcall(mrb, command, "type", 0, NULL);
  char* ctype = mrb_str_to_cstr(mrb, type);
  if (strcmp(ctype, "alpha") == 0)
  {
    BeginBlendMode(BLEND_ALPHA);
  }
  else if (strcmp(ctype, "multiply") == 0)
  {
    BeginBlendMode(BLEND_MULTIPLIED);
  }
  else if (strcmp(ctype, "additive") == 0)
  {
    BeginBlendMode(BLEND_ADDITIVE);
  }
  else if (strcmp(ctype, "colors") == 0)
  {
    BeginBlendMode(BLEND_ADD_COLORS);
  }
  else if (strcmp(ctype, "subtract") == 0)
  {
    BeginBlendMode(BLEND_SUBTRACT_COLORS);
  }
  else if (strcmp(ctype, "mask") == 0)
  {
    rlSetBlendFactorsSeparate(RL_ZERO, RL_SRC_ALPHA, RL_ZERO, RL_SRC_ALPHA, RL_FUNC_ADD, RL_FUNC_ADD);
    BeginBlendMode(BLEND_CUSTOM_SEPARATE);
  }
  else
  {
    mrb_raise(mrb, E_ARGUMENT_ERROR, "Invalid blend mode");
  }

  return mrb_nil_value();
}

mrb_value on_draw_blend_mode_end(mrb_state* mrb, mrb_value self)
{
  EndBlendMode();
  return mrb_nil_value();
}


mrb_value on_draw_texture(mrb_state* mrb, mrb_value self)
{
  mrb_value command;
  mrb_get_args(mrb, "o", &command);

  mrb_value texture = mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "texture"), 0, NULL);
  hp_texture_wrapper* wrapper = hp_texture_get(mrb, texture);

  float x = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_x, 0, NULL));
  hp_handle_error(mrb);

  float y = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_y, 0, NULL));
  hp_handle_error(mrb);

  float width = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_width, 0, NULL));
  float height = mrb_float(mrb_funcall_argv(mrb, command, hp_sym_height, 0, NULL));
  float rotation = mrb_float(mrb_funcall_argv(mrb, command, mrb_intern_lit(mrb, "rotation"), 0, NULL));
  bool flip = mrb_bool(mrb_funcall(mrb, command, "flip", 0, NULL));
  bool repeat = mrb_bool(mrb_funcall(mrb, command, "repeat", 0, NULL));

  hp_handle_error(mrb);

  // float scale = mrb_float(mrb_funcall(mrb, command, "scale", 0, NULL));

  float source_height = flip ? -(wrapper->texture.texture.height) : (wrapper->texture.texture.height);

  Rectangle source;
  if (repeat)
  {
    source = (Rectangle){ 0, 0, width, height};
    SetTextureWrap(wrapper->texture.texture, TEXTURE_WRAP_REPEAT);
  }
  else
  {
    SetTextureWrap(wrapper->texture.texture, TEXTURE_WRAP_CLAMP);
    source = (Rectangle){ 0, 0, (float)wrapper->texture.texture.width, source_height};
  }

  Rectangle dest = (Rectangle){ x, y, width, height};

  SetTextureFilter(wrapper->texture.texture, TEXTURE_FILTER_BILINEAR);
  DrawTexturePro(wrapper->texture.texture, source, dest, (Vector2){ 0, 0 }, rotation, WHITE);
  return mrb_nil_value();
}

mrb_value on_cursor_set(mrb_state* mrb, mrb_value self)
{
  mrb_sym sym;
  mrb_get_args(mrb, "n", &sym);
  const char* symbol = mrb_sym2name(mrb, sym);
  if (strcmp(symbol, "none") == 0 && !IsCursorHidden())
  {
    HideCursor();
  }
  else if(IsCursorHidden())
  {
    ShowCursor();
  }

  if (strcmp(symbol, "default") == 0)
  {
    SetMouseCursor(MOUSE_CURSOR_DEFAULT);
  }
  else if(strcmp(symbol, "arrow") == 0)
  {
    SetMouseCursor(MOUSE_CURSOR_ARROW);
  }
  else if(strcmp(symbol, "ibeam") == 0)
  {
    SetMouseCursor(MOUSE_CURSOR_IBEAM);
  }
  else if(strcmp(symbol, "crosshair") == 0)
  {
    SetMouseCursor(MOUSE_CURSOR_CROSSHAIR);
  }
  else if (strcmp(symbol, "pointer") == 0)
  {
    SetMouseCursor(MOUSE_CURSOR_POINTING_HAND);
  }
  else if (strcmp(symbol, "none") == 0)
  {
    //noop
  }
  else
  {
    mrb_raisef(mrb, E_ARGUMENT_ERROR, "Cursor %s not recognized (must also be a symbol)", symbol);
  }

  return mrb_nil_value();
}

mrb_value on_copy(mrb_state* mrb, mrb_value self)
{
  mrb_value t;
  mrb_get_args(mrb, "S", &t);
  const char* text = mrb_string_cstr(mrb, t);
  SetClipboardText(text);

  return mrb_nil_value();
}

mrb_value on_paste(mrb_state* mrb, mrb_value self)
{
  char* text = GetClipboardText();
  if (text)
  {
    return mrb_str_new_cstr(mrb, text);
  }

  return mrb_nil_value();
}

mrb_value on_can_render(mrb_state* mrb, mrb_value self)
{
  mrb_value canvas;
  mrb_get_args(mrb, "o", &canvas);

  int x = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, canvas, hp_sym_x, 0, NULL)));
  hp_handle_error(mrb);

  int y = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, canvas, hp_sym_y, 0, NULL)));
  hp_handle_error(mrb);

  int height = mrb_int(mrb, mrb_float_to_integer(mrb, mrb_funcall_argv(mrb, canvas, hp_sym_height, 0, NULL)));
  hp_handle_error(mrb);

  if (inside_scissori(x, y, height))
  {
    return mrb_true_value();
  }

  return mrb_false_value();
}

mrb_value on_resize_window(mrb_state* mrb, mrb_value self)
{
  mrb_value rwidth;
  mrb_value rheight;
  mrb_get_args(mrb, "oo", &rwidth, &rheight);

  int width = mrb_fixnum(rwidth);
  int height = mrb_fixnum(rheight);

  SetWindowSize(width, height);

  return mrb_nil_value();
}

mrb_value on_open_file(mrb_state* mrb, mrb_value self)
{
  mrb_value options;
  mrb_get_args(mrb, "o", &options);

  mrb_value rpath = mrb_hash_fetch(mrb, options, mrb_str_new_cstr(mrb, "path"), mrb_nil_value());
  mrb_value rfilter = mrb_hash_fetch(mrb, options, mrb_str_new_cstr(mrb, "filter"), mrb_nil_value());

  char* path = NULL;
  char* filter = NULL;

  if (!mrb_nil_p(rpath)) path = mrb_str_to_cstr(mrb, rpath);
  if (!mrb_nil_p(rfilter)) filter = mrb_str_to_cstr(mrb, rfilter);

  nfdchar_t* outpath = NULL;
  nfdresult_t result = NFD_OpenDialog(filter, path, &outpath);
  if (result == NFD_OKAY)
  {
    mrb_value res = mrb_str_new_cstr(mrb, outpath);
    free(outpath);
    return res;
  }
  else if (result == NFD_CANCEL)
  {
    return mrb_nil_value();
  }
  else
  {
    mrb_raise(mrb, E_STANDARD_ERROR, NFD_GetError());
  }
}

mrb_value on_save_file(mrb_state* mrb, mrb_value self)
{
  mrb_value options;
  mrb_get_args(mrb, "o", &options);

  mrb_value rpath = mrb_hash_fetch(mrb, options, mrb_str_new_cstr(mrb, "path"), mrb_nil_value());
  mrb_value rfilter = mrb_hash_fetch(mrb, options, mrb_str_new_cstr(mrb, "filter"), mrb_nil_value());

  char* path = NULL;
  char* filter = NULL;

  if (!mrb_nil_p(rpath)) path = mrb_str_to_cstr(mrb, rpath);
  if (!mrb_nil_p(rfilter)) filter = mrb_str_to_cstr(mrb, rfilter);

  nfdchar_t* outpath = NULL;
  nfdresult_t result = NFD_SaveDialog(filter, path, &outpath);
  if (result == NFD_OKAY)
  {
    mrb_value res = mrb_str_new_cstr(mrb, outpath);
    free(outpath);
    return res;
  }
  else if (result == NFD_CANCEL)
  {
    return mrb_nil_value();
  }
  else
  {
    mrb_raise(mrb, E_STANDARD_ERROR, NFD_GetError());
  }
}

#if defined(HP_VOICE)
static hp_speech* speech = NULL;

mrb_value on_speak(mrb_state* mrb, mrb_value self)
{ 
  const char* words;
  mrb_get_args(mrb, "z", &words);
  if (speech == NULL) return mrb_nil_value();

  hp_speech_start(speech, words);
  return mrb_nil_value();
}
#else
mrb_value on_speak(mrb_state* mrb, mrb_value self)
{
  return mrb_nil_value();
}
#endif

mrb_value on_close_window(mrb_state* mrb, mrb_value self)
{
  hp_running = false;
  return mrb_nil_value();
}

mrb_value on_set_title(mrb_state* mrb, mrb_value self)
{
  char* title;
  mrb_get_args(mrb, "z", &title);
  SetWindowTitle(title);
  return mrb_nil_value();
}

mrb_value on_set_window_pos(mrb_state* mrb, mrb_value self)
{
  mrb_int x;
  mrb_int y;
  mrb_get_args(mrb, "ii", &x, &y);
  SetWindowPosition((int)x, (int)y);
  return mrb_nil_value();
}

mrb_value on_get_monitor_size(mrb_state* mrb, mrb_value self)
{
  int i = GetCurrentMonitor();
  float w = GetMonitorWidth(i);
  float h = GetMonitorHeight(i);

  mrb_value ary = mrb_ary_new_capa(mrb, 2);
  mrb_ary_push(mrb, ary, mrb_float_value(mrb, w));
  mrb_ary_push(mrb, ary, mrb_float_value(mrb, h));
  return ary;
}

mrb_value on_screenshot(mrb_state* mrb, mrb_value self)
{
  const char* path;
  mrb_get_args(mrb, "z", &path);
  rlDrawRenderBatchActive();
  TakeScreenshot(path);
  return mrb_nil_value();
}

void hp_backend_render_callbacks(mrb_state* mrb, struct RClass* module)
{
  /* Top level callbacks */
  struct RProc* close_window_proc = mrb_proc_new_cfunc(mrb, on_close_window);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_close_window"), 0, NULL, mrb_obj_value(close_window_proc));

  struct RProc* set_title_proc = mrb_proc_new_cfunc(mrb, on_set_title);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_set_title"), 0, NULL, mrb_obj_value(set_title_proc));

  struct RProc* set_window_pos_proc = mrb_proc_new_cfunc(mrb, on_set_window_pos);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_set_window_position"), 0, NULL, mrb_obj_value(set_window_pos_proc));

  struct RProc* take_screenshot = mrb_proc_new_cfunc(mrb, on_screenshot);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_screenshot"), 0, NULL, mrb_obj_value(take_screenshot));

  struct RProc* get_monitor_size_proc = mrb_proc_new_cfunc(mrb, on_get_monitor_size);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_monitor_size"), 0, NULL, mrb_obj_value(get_monitor_size_proc));

  struct RProc* set_cursor_proc = mrb_proc_new_cfunc(mrb, on_cursor_set);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_set_mouse_cursor"), 0, NULL, mrb_obj_value(set_cursor_proc));

  struct RProc* copy_proc = mrb_proc_new_cfunc(mrb, on_copy);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_copy"), 0, NULL, mrb_obj_value(copy_proc));

  struct RProc* paste_proc = mrb_proc_new_cfunc(mrb, on_paste);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_paste"), 0, NULL, mrb_obj_value(paste_proc));

  struct RProc* can_render_proc = mrb_proc_new_cfunc(mrb, on_can_render);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_can_render"), 0, NULL, mrb_obj_value(can_render_proc));

  struct RProc* window_resize_proc = mrb_proc_new_cfunc(mrb, on_resize_window);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_resize_window"), 0, NULL, mrb_obj_value(window_resize_proc));

  struct RProc* open_file_proc = mrb_proc_new_cfunc(mrb, on_open_file);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_open_file"), 0, NULL, mrb_obj_value(open_file_proc));

  struct RProc* save_file_proc = mrb_proc_new_cfunc(mrb, on_save_file);
  mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_save_file"), 0, NULL, mrb_obj_value(save_file_proc));

  // struct RProc* speak_proc = mrb_proc_new_cfunc(mrb, on_speak);
  // mrb_funcall_with_block(mrb, mrb_obj_value(module), mrb_intern_lit(mrb, "on_speak"), 0, NULL, mrb_obj_value(speak_proc));

  /* Render callbacks */
  struct RClass* com_class = mrb_class_get_under(mrb, module, "Commands");
  
  struct RClass* circle_class = mrb_class_get_under(mrb, com_class, "Circle");
  struct RProc* circle_proc = mrb_proc_new_cfunc(mrb, on_draw_circle);
  mrb_funcall_with_block(mrb, mrb_obj_value(circle_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(circle_proc));
  
  struct RClass* line_class = mrb_class_get_under(mrb, com_class, "Line");
  struct RProc* line_proc = mrb_proc_new_cfunc(mrb, on_draw_line);
  mrb_funcall_with_block(mrb, mrb_obj_value(line_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(line_proc));

  struct RClass* polyline_class = mrb_class_get_under(mrb, com_class, "Polyline");
  struct RProc* polyline_proc = mrb_proc_new_cfunc(mrb, on_draw_polyline);
  mrb_funcall_with_block(mrb, mrb_obj_value(polyline_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(polyline_proc));

  struct RClass* rect_class = mrb_class_get_under(mrb, com_class, "Rectangle");
  struct RProc* rect_proc = mrb_proc_new_cfunc(mrb, on_draw_rect);
  mrb_funcall_with_block(mrb, mrb_obj_value(rect_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(rect_proc));

  struct RClass* text_class = mrb_class_get_under(mrb, com_class, "Text");
  struct RProc* text_proc = mrb_proc_new_cfunc(mrb, on_draw_text);
  mrb_funcall_with_block(mrb, mrb_obj_value(text_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(text_proc));

  struct RClass* scissor_begin_class = mrb_class_get_under(mrb, com_class, "ScissorBegin");
  struct RProc* scissor_begin_proc = mrb_proc_new_cfunc(mrb, on_draw_scissor_begin);
  mrb_funcall_with_block(mrb, mrb_obj_value(scissor_begin_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(scissor_begin_proc));

  struct RClass* scissor_end_class = mrb_class_get_under(mrb, com_class, "ScissorEnd");
  struct RProc* scissor_end_proc = mrb_proc_new_cfunc(mrb, on_draw_scissor_end);
  mrb_funcall_with_block(mrb, mrb_obj_value(scissor_end_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(scissor_end_proc));

  struct RClass* image_class = mrb_class_get_under(mrb, com_class, "Image");
  struct RProc* image_proc = mrb_proc_new_cfunc(mrb, on_draw_image);
  mrb_funcall_with_block(mrb, mrb_obj_value(image_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(image_proc));
  
  struct RClass* blend_mode_begin_class = mrb_class_get_under(mrb, com_class, "BlendModeBegin");
  struct RProc* blend_mode_begin_proc = mrb_proc_new_cfunc(mrb, on_draw_blend_mode_begin);
  mrb_funcall_with_block(mrb, mrb_obj_value(blend_mode_begin_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(blend_mode_begin_proc));

  struct RClass* blend_mode_end_class = mrb_class_get_under(mrb, com_class, "BlendModeEnd");
  struct RProc* blend_mode_end_proc = mrb_proc_new_cfunc(mrb, on_draw_blend_mode_end);
  mrb_funcall_with_block(mrb, mrb_obj_value(blend_mode_end_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(blend_mode_end_proc));

  struct RClass* shader_begin_class = mrb_class_get_under(mrb, com_class, "ShaderBegin");
  struct RProc* shader_begin_proc = mrb_proc_new_cfunc(mrb, on_draw_shader_begin);
  mrb_funcall_with_block(mrb, mrb_obj_value(shader_begin_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(shader_begin_proc));

  struct RClass* shader_end_class = mrb_class_get_under(mrb, com_class, "ShaderEnd");
  struct RProc* shader_end_proc = mrb_proc_new_cfunc(mrb, on_draw_shader_end);
  mrb_funcall_with_block(mrb, mrb_obj_value(shader_end_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(shader_end_proc));

  struct RClass* rotation_begin_class = mrb_class_get_under(mrb, com_class, "RotationBegin");
  struct RProc* rotation_begin_proc = mrb_proc_new_cfunc(mrb, on_draw_rotation_begin);
  mrb_funcall_with_block(mrb, mrb_obj_value(rotation_begin_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(rotation_begin_proc));

  struct RClass* rotation_end_class = mrb_class_get_under(mrb, com_class, "RotationEnd");
  struct RProc* rotation_end_proc = mrb_proc_new_cfunc(mrb, on_draw_rotation_end);
  mrb_funcall_with_block(mrb, mrb_obj_value(rotation_end_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(rotation_end_proc));

  struct RClass* translation_begin_class = mrb_class_get_under(mrb, com_class, "TranslationBegin");
  struct RProc* translation_begin_proc = mrb_proc_new_cfunc(mrb, on_draw_translation_begin);
  mrb_funcall_with_block(mrb, mrb_obj_value(translation_begin_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(translation_begin_proc));

  struct RClass* translation_end_class = mrb_class_get_under(mrb, com_class, "TranslationEnd");
  struct RProc* translation_end_proc = mrb_proc_new_cfunc(mrb, on_draw_translation_end);
  mrb_funcall_with_block(mrb, mrb_obj_value(translation_end_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(translation_end_proc));

  struct RClass* scale_begin_class = mrb_class_get_under(mrb, com_class, "ScaleBegin");
  struct RProc* scale_begin_proc = mrb_proc_new_cfunc(mrb, on_draw_scale_begin);
  mrb_funcall_with_block(mrb, mrb_obj_value(scale_begin_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(scale_begin_proc));

  struct RClass* scale_end_class = mrb_class_get_under(mrb, com_class, "ScaleEnd");
  struct RProc* scale_end_proc = mrb_proc_new_cfunc(mrb, on_draw_scale_end);
  mrb_funcall_with_block(mrb, mrb_obj_value(scale_end_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(scale_end_proc));

  struct RClass* texture_class = mrb_class_get_under(mrb, com_class, "Texture");
  struct RProc* texture_proc = mrb_proc_new_cfunc(mrb, on_draw_texture);
  mrb_funcall_with_block(mrb, mrb_obj_value(texture_class), mrb_intern_lit(mrb, "on_draw"), 0, NULL, mrb_obj_value(texture_proc));
}

void hp_process_input(mrb_state* mrb, mrb_value input, bool use_touch)
{
  mrb_value keyboard = mrb_funcall_argv(mrb, input, mrb_intern_lit(mrb, "keyboard"), 0, NULL);
  mrb_value mouse = mrb_funcall_argv(mrb, input, mrb_intern_lit(mrb, "mouse"), 0, NULL);

  // mrb_value input_keys = mrb_funcall_argv(mrb, keyboard, mrb_intern_lit(mrb, "keys"), 0, NULL);
  mrb_funcall_argv(mrb, keyboard, mrb_intern_lit(mrb, "reset"), 0, NULL);

  for (int i=109; i>0; i--)
  {
    mrb_value sym = mrb_symbol_value(hp_key_syms[i]);
    // mrb_symbol_value(mrb_intern_cstr(mrb, key_codes[i]));
    // mrb_value key = mrb_hash_get(mrb, input_keys, sym);
    mrb_value args[2] = {sym, mrb_bool_value(IsKeyDown(keys[i]))};
    mrb_funcall_argv(mrb, keyboard, mrb_intern_lit(mrb, "set"), 2, args);
  }

  if (use_touch)
  {
    /* set pos and count */
    mrb_value touch = mrb_funcall_argv(mrb, input, mrb_intern_lit(mrb, "touch"), 0, NULL);
    mrb_value touchpos = mrb_funcall(mrb, touch, "pos", 0, NULL);
    int touchx = GetTouchX();
    int touchy = GetTouchY();
    int touchcount = GetTouchPointCount();

    mrb_funcall(mrb, touchpos, "x=", 1, mrb_int_value(mrb, touchx));
    mrb_funcall(mrb, touchpos, "y=", 1, mrb_int_value(mrb, touchy));
    mrb_funcall(mrb, touch, "count=", 1, mrb_int_value(mrb, touchcount));

    /* set */
    int gesture = GetGestureDetected();
    float gesture_hold_duration = GetGestureHoldDuration();

    if (touchcount == 0 && was_touching && gesture == GESTURE_NONE)
    {
      mrb_funcall(mrb, touch, "set", 1, mrb_int_value(mrb, HP_TOUCH_RELEASED));
      was_touching = false;
    }
    else
    {
      mrb_funcall(mrb, touch, "set", 1, mrb_int_value(mrb, gesture));
      if (gesture != GESTURE_NONE) was_touching = true;
    }

    mrb_funcall(mrb, touch, "hold_duration=", 1, mrb_float_value(mrb, gesture_hold_duration));

    Vector2 gdragvec = GetGestureDragVector();
    float gdragangle = GetGestureDragAngle();
    Vector2 gpinchvec = GetGesturePinchVector();
    float gpinchangle = GetGesturePinchAngle();

    mrb_value drag = mrb_funcall(mrb, touch, "drag", 0, NULL);
    mrb_value dragpos = mrb_funcall(mrb, drag, "pos", 0, NULL);
    mrb_funcall(mrb, drag, "angle=", 1, mrb_float_value(mrb, gdragangle));
    mrb_funcall(mrb, dragpos, "x=", 1, mrb_float_value(mrb, gdragvec.x));
    mrb_funcall(mrb, dragpos, "y=", 1, mrb_float_value(mrb, gdragvec.y));

    mrb_value pinch = mrb_funcall(mrb, touch, "pinch", 0, NULL);
    mrb_value pinchpos = mrb_funcall(mrb, pinch, "pos", 0, NULL);
    mrb_funcall(mrb, pinch, "angle=", 1, mrb_float_value(mrb, gpinchangle));
    mrb_funcall(mrb, pinchpos, "x=", 1, mrb_float_value(mrb, gpinchvec.x));
    mrb_funcall(mrb, pinchpos, "y=", 1, mrb_float_value(mrb, gpinchvec.y));

    /* populate click events anyway*/
    mrb_value left = mrb_funcall_argv(mrb, mouse, mrb_intern_lit(mrb, "left"), 0, NULL);
    mrb_value lclicked = mrb_bool_value(gesture == GESTURE_TAP);
    mrb_value ldown =  mrb_bool_value(touchcount > 0);
    mrb_value lup = mrb_bool_value(touchcount <= 0);
    mrb_value lreleased = mrb_bool_value(gesture == GESTURE_TAP);

    mrb_funcall_argv(mrb, left, mrb_intern_lit(mrb, "clicked="), 1, &lclicked);
    mrb_funcall_argv(mrb, left, mrb_intern_lit(mrb, "down="), 1, &ldown);
    mrb_funcall_argv(mrb, left, mrb_intern_lit(mrb, "up="), 1, &lup);
    mrb_funcall_argv(mrb, left, mrb_intern_lit(mrb, "released="), 1, &lreleased);
    
    /* and pos events*/
    mrb_value pos = mrb_funcall_argv(mrb, mouse, mrb_intern_lit(mrb, "pos"), 0, NULL);
    mrb_funcall(mrb, pos, "x=", 1, mrb_int_value(mrb, touchx));
    mrb_funcall(mrb, pos, "y=", 1, mrb_int_value(mrb, touchy));
  }
  else
  {
    mrb_value left = mrb_funcall_argv(mrb, mouse, mrb_intern_lit(mrb, "left"), 0, NULL);
    mrb_value right = mrb_funcall_argv(mrb, mouse, mrb_intern_lit(mrb, "right"), 0, NULL);
    // mrb_value middle = mrb_funcall_argv(mrb, mouse, mrb_intern_lit(mrb, "middle"), 0, NULL);

    mrb_value scroll = mrb_float_value(mrb, GetMouseWheelMove());
    mrb_funcall_argv(mrb, mouse, mrb_intern_lit(mrb, "scroll="), 1, &scroll);

    mrb_value lclicked = mrb_bool_value(IsMouseButtonPressed(0));
    mrb_value ldown =  mrb_bool_value(IsMouseButtonDown(0));
    mrb_value lup = mrb_bool_value(IsMouseButtonUp(0));
    mrb_value lreleased = mrb_bool_value(IsMouseButtonReleased(0));

    mrb_funcall_argv(mrb, left, mrb_intern_lit(mrb, "clicked="), 1, &lclicked);
    mrb_funcall_argv(mrb, left, mrb_intern_lit(mrb, "down="), 1, &ldown);
    mrb_funcall_argv(mrb, left, mrb_intern_lit(mrb, "up="), 1, &lup);
    mrb_funcall_argv(mrb, left, mrb_intern_lit(mrb, "released="), 1, &lreleased);

    mrb_value rclicked = mrb_bool_value(IsMouseButtonPressed(2));
    mrb_value rdown =  mrb_bool_value(IsMouseButtonDown(2));
    mrb_value rup = mrb_bool_value(IsMouseButtonUp(2));
    mrb_value rreleased = mrb_bool_value(IsMouseButtonReleased(2));

    mrb_funcall_argv(mrb, right, mrb_intern_lit(mrb, "clicked="), 1, &rclicked);
    mrb_funcall_argv(mrb, right, mrb_intern_lit(mrb, "down="), 1, &rdown);
    mrb_funcall_argv(mrb, right, mrb_intern_lit(mrb, "up="), 1, &rup);
    mrb_funcall_argv(mrb, right, mrb_intern_lit(mrb, "released="), 1, &rreleased);

    mrb_value posy = mrb_float_value(mrb, GetMouseY());
    mrb_value posx = mrb_float_value(mrb, GetMouseX());
    mrb_value pos = mrb_funcall_argv(mrb, mouse, mrb_intern_lit(mrb, "pos"), 0, NULL);
    mrb_funcall_argv(mrb, pos, mrb_intern_lit(mrb, "y="), 1, &posy);
    mrb_funcall_argv(mrb, pos, mrb_intern_lit(mrb, "x="), 1, &posx);

    Vector2 d = GetMouseDelta();
    mrb_value deltay = mrb_float_value(mrb, d.y);
    mrb_value deltax = mrb_float_value(mrb, d.x);
    mrb_value delta = mrb_funcall_argv(mrb, mouse, mrb_intern_lit(mrb, "delta"), 0, NULL);
    mrb_funcall_argv(mrb, delta, mrb_intern_lit(mrb, "y="), 1, &deltay);
    mrb_funcall_argv(mrb, delta, mrb_intern_lit(mrb, "x="), 1, &deltax);
  }
}

#if defined(HP_VOICE)
AudioStream audio;
static uint32_t speech_sample_index = 0;
static bool audio_initialized = false;

// processes any speech with flite
void hp_process_speech(mrb_state* mrb, hp_speech* speech)
{
  if (hp_speech_speaking(speech)) {
    if (!audio_initialized) {
      pthread_mutex_lock(&hp_speech_mutex);
      SetAudioStreamBufferSizeDefault(4096);
      audio = LoadAudioStream(speech->sample_rate, 32, 1); 
      PlayAudioStream(audio);
      
      speech_sample_index = 0;
      audio_initialized = true;
      
      pthread_mutex_unlock(&hp_speech_mutex);
    }

    if (IsAudioStreamProcessed(audio)) {
      pthread_mutex_lock(&hp_speech_mutex);

      if (speech_sample_index < speech->sample_count) {
        uint32_t remaining = speech->sample_count - speech_sample_index;
        uint32_t chunk_size = (remaining > 4096) ? 4096 : remaining;

        float* current_chunk_ptr = speech->samples + speech_sample_index;
        UpdateAudioStream(audio, current_chunk_ptr, chunk_size);

        speech_sample_index += chunk_size;
      } else {
        UnloadAudioStream(audio);
        audio_initialized = false;
        speech_sample_index = 0;
        speech->speaking = false;
      }

      pthread_mutex_unlock(&hp_speech_mutex);
    }
  }
  else
  {
    struct RClass* hokusai = mrb_module_get(mrb, "Hokusai");
    mrb_value arr = mrb_funcall(mrb, mrb_obj_value(hokusai), "on_speak_words", 0, NULL);
    mrb_value words = mrb_ary_shift(mrb, arr);
    if (!(mrb_nil_p(words)))
    {
      const char* wordstr = mrb_str_to_cstr(mrb, words);
      hp_speech_start(speech, wordstr);
    }
  }
}

void hp_process_voice(mrb_state* mrb, hp_voice* voice, mrb_value app, int voicekey)
{
  // handle voice
  int ptt_key = voicekey;

  if (IsKeyPressed(ptt_key)) {
    f_log(F_LOG_INFO, "Toggle Record");
    hp_voice_toggle_recording(voice);
  }

  char* data = hp_voice_inbox_data(voice);
  if (data)
  {
    mrb_gv_set(mrb, mrb_intern_lit(mrb, "$voice"), mrb_str_new_cstr(mrb, data));
    struct RClass* hokusai_module = mrb_module_get(mrb, "Hokusai");
    struct RClass* voiceklass = mrb_class_get_under(mrb, hokusai_module, "Voice");
    mrb_funcall(mrb, mrb_obj_value(voiceklass), "walk", 1, app);
    mrb_funcall(mrb, mrb_obj_value(voiceklass), "consume", 1, mrb_str_new_cstr(mrb, data));

    f_log(F_LOG_INFO, "Voice: %s", data);
    free(data);
  }
}
#endif

int hp_backend_run(mrb_state* mrb, struct RClass* hokusai_module, mrb_value backend, mrb_value block)
{
  hp_running = true;
  hp_init_syms(mrb);
  textures = hashmap_new(sizeof(texture_cache), 0, 0, 0, texture_hash, texture_compare, texture_free, NULL);
  shaders = hashmap_new(sizeof(shader_cache), 0, 0, 0, shader_hash, shader_compare, shader_free, NULL);
  // glue setup glue
  mrb_value config = mrb_funcall_argv(mrb, backend, mrb_intern_lit(mrb, "config"), 0, NULL);
  if (mrb->exc) mrb_print_error(mrb);

  mrb_value on_reload = mrb_funcall(mrb, config, "on_reload_proc", 0, NULL);
  // mrb_value block = mrb_funcall_argv(mrb, backend, mrb_intern_lit(mrb, "app"), 0, NULL);
  mrb_value app = mrb_funcall(mrb, block, "class", 0, NULL);

  if (mrb->exc) mrb_print_error(mrb);

  mrb_value worker = mrb_funcall(mrb, mrb_obj_value(hokusai_module), "worker", 0, NULL);

  bool log = mrb_bool(mrb_funcall(mrb, config, "log", 0, NULL));
  if (log)
  {
    f_logger_set_level(F_LOG_FINE | F_LOG_DEBUG | F_LOG_INFO | F_LOG_WARN);
  }
  else
  {
    SetTraceLogLevel(LOG_ERROR); 
  }

  int config_flags = mrb_fixnum(mrb_funcall(mrb, config, "config_flags", 0, NULL));
  bool audio = mrb_bool(mrb_funcall(mrb, config, "audio", 0, NULL));

  struct RClass* input_class = mrb_class_get_under(mrb, hokusai_module, "Input");
  struct RClass* painter_class = mrb_class_get_under(mrb, hokusai_module, "Painter");
  struct RClass* canvas_class = mrb_class_get_under(mrb, hokusai_module, "Canvas");

  mrb_value input = mrb_obj_new(mrb, input_class, 0, NULL);

  if (mrb->exc) mrb_print_error(mrb);
  // raylib stuff
  SetConfigFlags(config_flags);
  int width = mrb_int(mrb, mrb_funcall_argv(mrb, config, hp_sym_width, 0, NULL));
  int height = mrb_int(mrb, mrb_funcall_argv(mrb, config, hp_sym_height, 0, NULL));
  const char* title = mrb_string_cstr(mrb,  mrb_funcall_argv(mrb, config, mrb_intern_lit(mrb, "title"), 0, NULL));
  bool draw_fps = mrb_bool(mrb_funcall(mrb, config, "draw_fps", 0, NULL));
  mrb_value mrb_fps = mrb_funcall(mrb, config, "fps", 0, NULL);
  int fps = mrb_nil_p(mrb_fps) ? 60 : mrb_int(mrb, mrb_fps);
  bool event_waiting = mrb_bool(mrb_funcall(mrb, config, "event_waiting", 0, NULL));
  bool use_touch = mrb_bool(mrb_funcall(mrb, config, "touch", 0, NULL));
  bool use_voice = mrb_bool(mrb_funcall(mrb, config, "voice", 0, NULL));
  bool use_speech = mrb_bool(mrb_funcall(mrb, config, "speech", 0, NULL));
  bool use_accessibilty = mrb_bool(mrb_funcall(mrb, config, "voice_accessibility", 0, NULL));
  bool automated = mrb_bool(mrb_funcall(mrb, config, "automated", 0, NULL));
  mrb_value automation_mod = mrb_obj_value(mrb_module_get_under(mrb, hokusai_module, "Automation"));
  bool resize = false;
  if (use_touch) mrb_funcall(mrb, input, "support_touch!", 0, NULL);

#if defined(HP_VOICE)
mrb_value key_codes = mrb_const_get(mrb, mrb_obj_value(hokusai_module), mrb_intern_lit(mrb, "KEY_CODES"));
mrb_value hot_key = mrb_funcall(mrb, config, "voice_accessibility_hot_key", 0, NULL);
mrb_value voice_trigger = mrb_hash_get(mrb, key_codes, hot_key);
int rl_voice_key = mrb_int(mrb, voice_trigger); 

char* voice_model_path = NULL;
hp_voice* voice = NULL;

if (use_voice)
{
  char* model_path = mrb_str_to_cstr(mrb, mrb_funcall(mrb, config, "voice_model_path", 0, NULL));
  voice = hp_voice_init(model_path);
}
if (use_speech)
{
  speech = hp_speech_init();
}
#endif

  InitWindow(width, height, title);
  SetExitKey(KEY_NULL); 

  SetTargetFPS(fps);
  if (audio && !IsAudioDeviceReady()) {
    InitAudioDevice();
  }

  struct RClass* hokusai_backend = mrb_class_get_under(mrb, hokusai_module, "Backend");
  mrb_funcall(mrb, mrb_obj_value(hokusai_backend), "load_dependency_assets", 0, NULL);
  // mrb_value block = mrb_funcall_argv(mrb, app, mrb_intern_lit(mrb, "mount"), 0, NULL);
  mrb_value after_load_proc = mrb_funcall_argv(mrb, config, mrb_intern_lit(mrb, "after_load_cb"), 0, NULL);
  if(!mrb_nil_p(after_load_proc)) mrb_funcall_argv(mrb, after_load_proc, mrb_intern_lit(mrb, "call"), 0, NULL);
  mrb_value automation_driver = mrb_nil_value();
  if (automated)
  {
    automation_driver = mrb_funcall(mrb, config, "automation_driver", 0, NULL);
    mrb_funcall(mrb, automation_driver, "serve", 0, NULL);
  }
  
  // SetTraceLogLevel(LOG_ERROR); 
  while(!WindowShouldClose() && hp_running)
  {
    if (IsWindowFocused())
    {
      DisableEventWaiting();
    }
    else if(event_waiting)
    {
      EnableEventWaiting();
    }
    
    BeginDrawing();
      // manage hot reload
      if (!mrb_nil_p(on_reload))
      {
        if (mrb_test(mrb_funcall(mrb, on_reload, "call", 0, NULL)))
        {          
          mrb_value new_block = mrb_funcall_argv(mrb, app, mrb_intern_lit(mrb, "mount"), 0, NULL);
          if (mrb->exc)
          {
            mrb_print_error(mrb);
          }
          else
          {
            mrb_funcall(mrb, mrb_obj_value(hokusai_module), "copy_state", 2, block, new_block);
            block = new_block;
          }
        }
      }
    // audio frame
    f_log(F_LOG_DEBUG, "processing audio frame");
#if defined(HP_VOICE)
    if (voice) hp_process_voice(mrb, voice, block, rl_voice_key);
    if (speech) hp_process_speech(mrb, speech);
#endif
    f_log(F_LOG_DEBUG, "processed audio frame");
      if (automated)
      {
        mrb_funcall(mrb, input, "idle!", 0, NULL);
      }
      else
      {
        hp_process_input(mrb, input, use_touch);
      }
      int render_width = GetScreenWidth();
      int render_height = GetScreenHeight();

      if (render_width != width || render_height != height)
      {
        resize = true;
        width = render_width;
        height = render_height;
      }
      else
      {
        resize = false;
      }

      mrb_value ccargs[] = { mrb_float_value(mrb, 1.0 * render_width), mrb_float_value(mrb, 1.0 * render_height), mrb_float_value(mrb, 0.0), mrb_float_value(mrb, 0.0) };
      mrb_value canvas = mrb_obj_new(mrb, canvas_class, 4, ccargs);

      ClearBackground(RAYWHITE);
        mrb_value pargs[3] = {block, input, automation_driver};
        mrb_value painter = mrb_obj_new(mrb, painter_class, 3, pargs);
        if (mrb->exc) mrb_print_error(mrb);

        mrb_value render_args[] = {canvas, mrb_bool_value(resize)};
        f_log(F_LOG_FINE, "render");
        mrb_funcall_argv(mrb, painter, mrb_intern_lit(mrb, "render"), 2, render_args);
        if (automated) mrb_funcall(mrb, automation_driver, "tick", 0, NULL);

        if (draw_fps)
        {
          DrawFPS(10, 10);
        }

      f_log(F_LOG_FINE, "update");
      mrb_funcall_argv(mrb, mrb_obj_value(hokusai_module), mrb_intern_lit(mrb, "update"), 1, &block);
      hp_handle_error(mrb);
      f_log(F_LOG_FINE, "after update");
    EndDrawing();

    mrb_funcall(mrb, worker, "run", 1, mrb_int_value(mrb, 2));
    f_log(F_LOG_FINE, "End drawing");
  }

  mrb_funcall(mrb, mrb_obj_value(hokusai_module), "exit", 0, NULL);

#if defined(HP_VOICE)
  if (speech) hp_speech_free(speech);
  if (voice) hp_voice_free(voice);
#endif
  if (audio && IsAudioDeviceReady()) CloseAudioDevice();
  hashmap_free(textures);
  hashmap_free(shaders);
  return 0;
}
#endif