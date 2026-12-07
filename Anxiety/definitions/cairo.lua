---@meta

-- Generated editor metadata. Never require this file at runtime.

---@alias cairo_antialias_t integer

---@alias cairo_bool_t integer

---@alias cairo_content_t integer

---@alias cairo_extend_t integer

---@alias cairo_fill_rule_t integer

---@alias cairo_filter_t integer

---@class cairo_font_extents_t: userdata
---@field ascent number
---@field descent number
---@field height number
---@field max_x_advance number
---@field max_y_advance number
cairo_font_extents_t = {}

--- Binding for `create_cairo_font_extents_t`.
---@return cairo_font_extents_t
function cairo_font_extents_t:create() end

--- Binding for `destroy_cairo_font_extents_t`.
---@param pointer cairo_font_extents_t
function cairo_font_extents_t:destroy(pointer) end

---@class cairo_font_face_t: userdata

---@class cairo_font_options_t: userdata

---@alias cairo_font_slant_t integer

---@alias cairo_font_type_t integer

---@alias cairo_font_weight_t integer

---@alias cairo_format_t integer

---@class cairo_glyph_t: userdata
---@field index integer
---@field x number
---@field y number
cairo_glyph_t = {}

---@alias cairo_hint_metrics_t integer

---@alias cairo_hint_style_t integer

---@alias cairo_line_cap_t integer

---@alias cairo_line_join_t integer

---@class cairo_matrix_t: userdata
---@field xx number
---@field yx number
---@field xy number
---@field yy number
---@field x0 number
---@field y0 number
cairo_matrix_t = {}

--- Binding for `create_cairo_matrix_t`.
---@return cairo_matrix_t
function cairo_matrix_t:create() end

--- Binding for `destroy_cairo_matrix_t`.
---@param pointer cairo_matrix_t
function cairo_matrix_t:destroy(pointer) end

---@alias cairo_operator_t integer

---@alias cairo_path_data_type_t integer

---@class cairo_path_t: userdata
---@field status cairo_status_t
---@field num_data integer
cairo_path_t = {}

---@class cairo_pattern_t: userdata

---@alias cairo_pattern_type_t integer

---@class cairo_rectangle_list_t: userdata
---@field status cairo_status_t
---@field rectangles cairo_rectangle_t
---@field num_rectangles integer
cairo_rectangle_list_t = {}

---@class cairo_rectangle_t: userdata
cairo_rectangle_t = {}

---@class cairo_scaled_font_t: userdata

---@alias cairo_status_t integer

---@alias cairo_subpixel_order_t integer

---@class cairo_surface_t: userdata

---@alias cairo_surface_type_t integer

---@class cairo_t: userdata

---@alias cairo_text_alignment_t integer

---@alias cairo_text_cluster_flags_t integer

---@class cairo_text_cluster_t: userdata
---@field num_bytes integer
---@field num_glyphs integer
cairo_text_cluster_t = {}

---@class cairo_text_extents_t: userdata
---@field x_bearing number
---@field y_bearing number
---@field width number
---@field height number
---@field x_advance number
---@field y_advance number
cairo_text_extents_t = {}

--- Binding for `create_cairo_text_extents_t`.
---@return cairo_text_extents_t
function cairo_text_extents_t:create() end

--- Binding for `destroy_cairo_text_extents_t`.
---@param pointer cairo_text_extents_t
function cairo_text_extents_t:destroy(pointer) end

---@class cairo_user_data_key_t: userdata
---@field unused integer
cairo_user_data_key_t = {}

---@type cairo_antialias_t
CAIRO_ANTIALIAS_DEFAULT = 0

---@type cairo_antialias_t
CAIRO_ANTIALIAS_NONE = 0

---@type cairo_antialias_t
CAIRO_ANTIALIAS_GRAY = 0

---@type cairo_antialias_t
CAIRO_ANTIALIAS_SUBPIXEL = 0

---@type cairo_content_t
CAIRO_CONTENT_COLOR = 0

---@type cairo_content_t
CAIRO_CONTENT_ALPHA = 0

---@type cairo_content_t
CAIRO_CONTENT_COLOR_ALPHA = 0

---@type cairo_extend_t
CAIRO_EXTEND_NONE = 0

---@type cairo_extend_t
CAIRO_EXTEND_REPEAT = 0

---@type cairo_extend_t
CAIRO_EXTEND_REFLECT = 0

---@type cairo_extend_t
CAIRO_EXTEND_PAD = 0

---@type cairo_fill_rule_t
CAIRO_FILL_RULE_WINDING = 0

---@type cairo_fill_rule_t
CAIRO_FILL_RULE_EVEN_ODD = 0

---@type cairo_filter_t
CAIRO_FILTER_FAST = 0

---@type cairo_filter_t
CAIRO_FILTER_GOOD = 0

---@type cairo_filter_t
CAIRO_FILTER_BEST = 0

---@type cairo_filter_t
CAIRO_FILTER_NEAREST = 0

---@type cairo_filter_t
CAIRO_FILTER_BILINEAR = 0

---@type cairo_filter_t
CAIRO_FILTER_GAUSSIAN = 0

---@type cairo_font_slant_t
CAIRO_FONT_SLANT_NORMAL = 0

---@type cairo_font_slant_t
CAIRO_FONT_SLANT_ITALIC = 0

---@type cairo_font_slant_t
CAIRO_FONT_SLANT_OBLIQUE = 0

---@type cairo_font_type_t
CAIRO_FONT_TYPE_TOY = 0

---@type cairo_font_type_t
CAIRO_FONT_TYPE_FT = 0

---@type cairo_font_type_t
CAIRO_FONT_TYPE_WIN32 = 0

---@type cairo_font_type_t
CAIRO_FONT_TYPE_QUARTZ = 0

---@type cairo_font_type_t
CAIRO_FONT_TYPE_USER = 0

---@type cairo_font_weight_t
CAIRO_FONT_WEIGHT_NORMAL = 0

---@type cairo_font_weight_t
CAIRO_FONT_WEIGHT_BOLD = 0

---@type cairo_format_t
CAIRO_FORMAT_ARGB32 = 0

---@type cairo_format_t
CAIRO_FORMAT_RGB24 = 0

---@type cairo_format_t
CAIRO_FORMAT_A8 = 0

---@type cairo_format_t
CAIRO_FORMAT_A1 = 0

---@type cairo_hint_metrics_t
CAIRO_HINT_METRICS_DEFAULT = 0

---@type cairo_hint_metrics_t
CAIRO_HINT_METRICS_OFF = 0

---@type cairo_hint_metrics_t
CAIRO_HINT_METRICS_ON = 0

---@type cairo_hint_style_t
CAIRO_HINT_STYLE_DEFAULT = 0

---@type cairo_hint_style_t
CAIRO_HINT_STYLE_NONE = 0

---@type cairo_hint_style_t
CAIRO_HINT_STYLE_SLIGHT = 0

---@type cairo_hint_style_t
CAIRO_HINT_STYLE_MEDIUM = 0

---@type cairo_hint_style_t
CAIRO_HINT_STYLE_FULL = 0

---@type cairo_line_cap_t
CAIRO_LINE_CAP_BUTT = 0

---@type cairo_line_cap_t
CAIRO_LINE_CAP_ROUND = 0

---@type cairo_line_cap_t
CAIRO_LINE_CAP_SQUARE = 0

---@type cairo_line_join_t
CAIRO_LINE_JOIN_MITER = 0

---@type cairo_line_join_t
CAIRO_LINE_JOIN_ROUND = 0

---@type cairo_line_join_t
CAIRO_LINE_JOIN_BEVEL = 0

---@type cairo_operator_t
CAIRO_OPERATOR_CLEAR = 0

---@type cairo_operator_t
CAIRO_OPERATOR_SOURCE = 0

---@type cairo_operator_t
CAIRO_OPERATOR_OVER = 0

---@type cairo_operator_t
CAIRO_OPERATOR_IN = 0

---@type cairo_operator_t
CAIRO_OPERATOR_OUT = 0

---@type cairo_operator_t
CAIRO_OPERATOR_ATOP = 0

---@type cairo_operator_t
CAIRO_OPERATOR_DEST = 0

---@type cairo_operator_t
CAIRO_OPERATOR_DEST_OVER = 0

---@type cairo_operator_t
CAIRO_OPERATOR_DEST_IN = 0

---@type cairo_operator_t
CAIRO_OPERATOR_DEST_OUT = 0

---@type cairo_operator_t
CAIRO_OPERATOR_DEST_ATOP = 0

---@type cairo_operator_t
CAIRO_OPERATOR_XOR = 0

---@type cairo_operator_t
CAIRO_OPERATOR_ADD = 0

---@type cairo_operator_t
CAIRO_OPERATOR_SATURATE = 0

---@type cairo_operator_t
CAIRO_OPERATOR_MULTIPLY = 0

---@type cairo_operator_t
CAIRO_OPERATOR_SCREEN = 0

---@type cairo_operator_t
CAIRO_OPERATOR_OVERLAY = 0

---@type cairo_operator_t
CAIRO_OPERATOR_DARKEN = 0

---@type cairo_operator_t
CAIRO_OPERATOR_LIGHTEN = 0

---@type cairo_operator_t
CAIRO_OPERATOR_COLOR_DODGE = 0

---@type cairo_operator_t
CAIRO_OPERATOR_COLOR_BURN = 0

---@type cairo_operator_t
CAIRO_OPERATOR_HARD_LIGHT = 0

---@type cairo_operator_t
CAIRO_OPERATOR_SOFT_LIGHT = 0

---@type cairo_operator_t
CAIRO_OPERATOR_DIFFERENCE = 0

---@type cairo_operator_t
CAIRO_OPERATOR_EXCLUSION = 0

---@type cairo_operator_t
CAIRO_OPERATOR_HSL_HUE = 0

---@type cairo_operator_t
CAIRO_OPERATOR_HSL_SATURATION = 0

---@type cairo_operator_t
CAIRO_OPERATOR_HSL_COLOR = 0

---@type cairo_operator_t
CAIRO_OPERATOR_HSL_LUMINOSITY = 0

---@type cairo_path_data_type_t
CAIRO_PATH_MOVE_TO = 0

---@type cairo_path_data_type_t
CAIRO_PATH_LINE_TO = 0

---@type cairo_path_data_type_t
CAIRO_PATH_CURVE_TO = 0

---@type cairo_path_data_type_t
CAIRO_PATH_CLOSE_PATH = 0

---@type cairo_pattern_type_t
CAIRO_PATTERN_TYPE_SOLID = 0

---@type cairo_pattern_type_t
CAIRO_PATTERN_TYPE_SURFACE = 0

---@type cairo_pattern_type_t
CAIRO_PATTERN_TYPE_LINEAR = 0

---@type cairo_pattern_type_t
CAIRO_PATTERN_TYPE_RADIAL = 0

---@type cairo_pattern_type_t
CAIRO_PATTERN_TYPE_MESH = 0

---@type cairo_pattern_type_t
CAIRO_PATTERN_TYPE_RASTER_SOURCE = 0

---@type cairo_status_t
CAIRO_STATUS_SUCCESS = 0

---@type cairo_status_t
CAIRO_STATUS_NO_MEMORY = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_RESTORE = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_POP_GROUP = 0

---@type cairo_status_t
CAIRO_STATUS_NO_CURRENT_POINT = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_MATRIX = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_STATUS = 0

---@type cairo_status_t
CAIRO_STATUS_NULL_POINTER = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_STRING = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_PATH_DATA = 0

---@type cairo_status_t
CAIRO_STATUS_READ_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_WRITE_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_SURFACE_FINISHED = 0

---@type cairo_status_t
CAIRO_STATUS_SURFACE_TYPE_MISMATCH = 0

---@type cairo_status_t
CAIRO_STATUS_PATTERN_TYPE_MISMATCH = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_CONTENT = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_FORMAT = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_VISUAL = 0

---@type cairo_status_t
CAIRO_STATUS_FILE_NOT_FOUND = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_DASH = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_DSC_COMMENT = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_INDEX = 0

---@type cairo_status_t
CAIRO_STATUS_CLIP_NOT_REPRESENTABLE = 0

---@type cairo_status_t
CAIRO_STATUS_TEMP_FILE_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_STRIDE = 0

---@type cairo_status_t
CAIRO_STATUS_FONT_TYPE_MISMATCH = 0

---@type cairo_status_t
CAIRO_STATUS_USER_FONT_IMMUTABLE = 0

---@type cairo_status_t
CAIRO_STATUS_USER_FONT_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_NEGATIVE_COUNT = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_CLUSTERS = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_SLANT = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_WEIGHT = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_SIZE = 0

---@type cairo_status_t
CAIRO_STATUS_USER_FONT_NOT_IMPLEMENTED = 0

---@type cairo_status_t
CAIRO_STATUS_DEVICE_TYPE_MISMATCH = 0

---@type cairo_status_t
CAIRO_STATUS_DEVICE_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_INVALID_MESH_CONSTRUCTION = 0

---@type cairo_status_t
CAIRO_STATUS_DEVICE_FINISHED = 0

---@type cairo_status_t
CAIRO_STATUS_JBIG2_GLOBAL_MISSING = 0

---@type cairo_status_t
CAIRO_STATUS_PNG_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_FREETYPE_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_WIN32_GDI_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_TAG_ERROR = 0

---@type cairo_status_t
CAIRO_STATUS_LAST_STATUS = 0

---@type cairo_subpixel_order_t
CAIRO_SUBPIXEL_ORDER_DEFAULT = 0

---@type cairo_subpixel_order_t
CAIRO_SUBPIXEL_ORDER_RGB = 0

---@type cairo_subpixel_order_t
CAIRO_SUBPIXEL_ORDER_BGR = 0

---@type cairo_subpixel_order_t
CAIRO_SUBPIXEL_ORDER_VRGB = 0

---@type cairo_subpixel_order_t
CAIRO_SUBPIXEL_ORDER_VBGR = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_IMAGE = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_PDF = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_PS = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_XLIB = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_XCB = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_GLITZ = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_QUARTZ = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_WIN32 = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_BEOS = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_DIRECTFB = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_SVG = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_OS2 = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_WIN32_PRINTING = 0

---@type cairo_surface_type_t
CAIRO_SURFACE_TYPE_QUARTZ_IMAGE = 0

---@type cairo_text_alignment_t
CAIRO_TEXT_ALIGN_LEFT = 0

---@type cairo_text_alignment_t
CAIRO_TEXT_ALIGN_RIGHT = 0

---@type cairo_text_alignment_t
CAIRO_TEXT_ALIGN_CENTER = 0

---@type cairo_text_cluster_flags_t
CAIRO_TEXT_CLUSTER_FLAG_BACKWARD = 0

--- Binding for `cairo_append_path`.
---@param cr cairo_t
---@param path cairo_path_t
function cairo_append_path(cr, path) end

--- Binding for `cairo_arc`.
---@param cr cairo_t
---@param xc number
---@param yc number
---@param radius number
---@param angle1 number
---@param angle2 number
function cairo_arc(cr, xc, yc, radius, angle1, angle2) end

--- Binding for `cairo_arc_negative`.
---@param cr cairo_t
---@param xc number
---@param yc number
---@param radius number
---@param angle1 number
---@param angle2 number
function cairo_arc_negative(cr, xc, yc, radius, angle1, angle2) end

--- Binding for `cairo_clip`.
---@param cr cairo_t
function cairo_clip(cr) end

--- Binding for `cairo_clip_preserve`.
---@param cr cairo_t
function cairo_clip_preserve(cr) end

--- Binding for `cairo_close_path`.
---@param cr cairo_t
function cairo_close_path(cr) end

--- Binding for `cairo_copy_clip_rectangle_list`.
---@param cr cairo_t
---@return cairo_rectangle_list_t
function cairo_copy_clip_rectangle_list(cr) end

--- Binding for `cairo_copy_page`.
---@param cr cairo_t
function cairo_copy_page(cr) end

--- Binding for `cairo_copy_path`.
---@param cr cairo_t
---@return cairo_path_t
function cairo_copy_path(cr) end

--- Binding for `cairo_copy_path_flat`.
---@param cr cairo_t
---@return cairo_path_t
function cairo_copy_path_flat(cr) end

--- Binding for `cairo_create`.
---@param target cairo_surface_t
---@return cairo_t
function cairo_create(target) end

--- Binding for `cairo_curve_to`.
---@param cr cairo_t
---@param x1 number
---@param y1 number
---@param x2 number
---@param y2 number
---@param x3 number
---@param y3 number
function cairo_curve_to(cr, x1, y1, x2, y2, x3, y3) end

--- Binding for `cairo_debug_reset_static_data`.
function cairo_debug_reset_static_data() end

--- Binding for `cairo_destroy`.
---@param cr cairo_t
function cairo_destroy(cr) end

--- Binding for `cairo_fill`.
---@param cr cairo_t
function cairo_fill(cr) end

--- Binding for `cairo_fill_preserve`.
---@param cr cairo_t
function cairo_fill_preserve(cr) end

--- Binding for `cairo_font_extents`.
---@param cr cairo_t
---@param extents cairo_font_extents_t
function cairo_font_extents(cr, extents) end

--- Binding for `cairo_font_face_destroy`.
---@param font_face cairo_font_face_t
function cairo_font_face_destroy(font_face) end

--- Binding for `cairo_font_face_get_reference_count`.
---@param font_face cairo_font_face_t
---@return integer
function cairo_font_face_get_reference_count(font_face) end

--- Binding for `cairo_font_face_get_type`.
---@param font_face cairo_font_face_t
---@return cairo_font_type_t
function cairo_font_face_get_type(font_face) end

--- Binding for `cairo_font_face_get_user_data`.
---@param font_face cairo_font_face_t
---@param key cairo_user_data_key_t
---@return userdata
function cairo_font_face_get_user_data(font_face, key) end

--- Binding for `cairo_font_face_reference`.
---@param font_face cairo_font_face_t
---@return cairo_font_face_t
function cairo_font_face_reference(font_face) end

--- Binding for `cairo_font_face_status`.
---@param font_face cairo_font_face_t
---@return cairo_status_t
function cairo_font_face_status(font_face) end

--- Binding for `cairo_font_options_copy`.
---@param original cairo_font_options_t
---@return cairo_font_options_t
function cairo_font_options_copy(original) end

--- Binding for `cairo_font_options_create`.
---@return cairo_font_options_t
function cairo_font_options_create() end

--- Binding for `cairo_font_options_destroy`.
---@param options cairo_font_options_t
function cairo_font_options_destroy(options) end

--- Binding for `cairo_font_options_equal`.
---@param options cairo_font_options_t
---@param other cairo_font_options_t
---@return cairo_bool_t
function cairo_font_options_equal(options, other) end

--- Binding for `cairo_font_options_get_antialias`.
---@param options cairo_font_options_t
---@return cairo_antialias_t
function cairo_font_options_get_antialias(options) end

--- Binding for `cairo_font_options_get_hint_metrics`.
---@param options cairo_font_options_t
---@return cairo_hint_metrics_t
function cairo_font_options_get_hint_metrics(options) end

--- Binding for `cairo_font_options_get_hint_style`.
---@param options cairo_font_options_t
---@return cairo_hint_style_t
function cairo_font_options_get_hint_style(options) end

--- Binding for `cairo_font_options_get_subpixel_order`.
---@param options cairo_font_options_t
---@return cairo_subpixel_order_t
function cairo_font_options_get_subpixel_order(options) end

--- Binding for `cairo_font_options_hash`.
---@param options cairo_font_options_t
---@return integer
function cairo_font_options_hash(options) end

--- Binding for `cairo_font_options_merge`.
---@param options cairo_font_options_t
---@param other cairo_font_options_t
function cairo_font_options_merge(options, other) end

--- Binding for `cairo_font_options_set_antialias`.
---@param options cairo_font_options_t
---@param antialias cairo_antialias_t
function cairo_font_options_set_antialias(options, antialias) end

--- Binding for `cairo_font_options_set_hint_metrics`.
---@param options cairo_font_options_t
---@param hint_metrics cairo_hint_metrics_t
function cairo_font_options_set_hint_metrics(options, hint_metrics) end

--- Binding for `cairo_font_options_set_hint_style`.
---@param options cairo_font_options_t
---@param hint_style cairo_hint_style_t
function cairo_font_options_set_hint_style(options, hint_style) end

--- Binding for `cairo_font_options_set_subpixel_order`.
---@param options cairo_font_options_t
---@param subpixel_order cairo_subpixel_order_t
function cairo_font_options_set_subpixel_order(options, subpixel_order) end

--- Binding for `cairo_font_options_status`.
---@param options cairo_font_options_t
---@return cairo_status_t
function cairo_font_options_status(options) end

--- Binding for `cairo_format_stride_for_width`.
---@param format cairo_format_t
---@param width integer
---@return integer
function cairo_format_stride_for_width(format, width) end

--- Binding for `cairo_get_antialias`.
---@param cr cairo_t
---@return cairo_antialias_t
function cairo_get_antialias(cr) end

--- Binding for `cairo_get_dash_count`.
---@param cr cairo_t
---@return integer
function cairo_get_dash_count(cr) end

--- Binding for `cairo_get_fill_rule`.
---@param cr cairo_t
---@return cairo_fill_rule_t
function cairo_get_fill_rule(cr) end

--- Binding for `cairo_get_font_face`.
---@param cr cairo_t
---@return cairo_font_face_t
function cairo_get_font_face(cr) end

--- Binding for `cairo_get_font_matrix`.
---@param cr cairo_t
---@param matrix cairo_matrix_t
function cairo_get_font_matrix(cr, matrix) end

--- Binding for `cairo_get_font_options`.
---@param cr cairo_t
---@param options cairo_font_options_t
function cairo_get_font_options(cr, options) end

--- Binding for `cairo_get_group_target`.
---@param cr cairo_t
---@return cairo_surface_t
function cairo_get_group_target(cr) end

--- Binding for `cairo_get_line_cap`.
---@param cr cairo_t
---@return cairo_line_cap_t
function cairo_get_line_cap(cr) end

--- Binding for `cairo_get_line_join`.
---@param cr cairo_t
---@return cairo_line_join_t
function cairo_get_line_join(cr) end

--- Binding for `cairo_get_line_width`.
---@param cr cairo_t
---@return number
function cairo_get_line_width(cr) end

--- Binding for `cairo_get_matrix`.
---@param cr cairo_t
---@param matrix cairo_matrix_t
function cairo_get_matrix(cr, matrix) end

--- Binding for `cairo_get_miter_limit`.
---@param cr cairo_t
---@return number
function cairo_get_miter_limit(cr) end

--- Binding for `cairo_get_operator`.
---@param cr cairo_t
---@return cairo_operator_t
function cairo_get_operator(cr) end

--- Binding for `cairo_get_reference_count`.
---@param cr cairo_t
---@return integer
function cairo_get_reference_count(cr) end

--- Binding for `cairo_get_scaled_font`.
---@param cr cairo_t
---@return cairo_scaled_font_t
function cairo_get_scaled_font(cr) end

--- Binding for `cairo_get_source`.
---@param cr cairo_t
---@return cairo_pattern_t
function cairo_get_source(cr) end

--- Binding for `cairo_get_target`.
---@param cr cairo_t
---@return cairo_surface_t
function cairo_get_target(cr) end

--- Binding for `cairo_get_tolerance`.
---@param cr cairo_t
---@return number
function cairo_get_tolerance(cr) end

--- Binding for `cairo_get_user_data`.
---@param cr cairo_t
---@param key cairo_user_data_key_t
---@return userdata
function cairo_get_user_data(cr, key) end

--- Binding for `cairo_glyph_allocate`.
---@param num_glyphs integer
---@return cairo_glyph_t
function cairo_glyph_allocate(num_glyphs) end

--- Binding for `cairo_glyph_extents`.
---@param cr cairo_t
---@param glyphs cairo_glyph_t
---@param num_glyphs integer
---@param extents cairo_text_extents_t
function cairo_glyph_extents(cr, glyphs, num_glyphs, extents) end

--- Binding for `cairo_glyph_free`.
---@param glyphs cairo_glyph_t
function cairo_glyph_free(glyphs) end

--- Binding for `cairo_glyph_path`.
---@param cr cairo_t
---@param glyphs cairo_glyph_t
---@param num_glyphs integer
function cairo_glyph_path(cr, glyphs, num_glyphs) end

--- Binding for `cairo_has_current_point`.
---@param cr cairo_t
---@return cairo_bool_t
function cairo_has_current_point(cr) end

--- Binding for `cairo_identity_matrix`.
---@param cr cairo_t
function cairo_identity_matrix(cr) end

--- Binding for `cairo_image_surface_create`.
---@param format cairo_format_t
---@param width integer
---@param height integer
---@return cairo_surface_t
function cairo_image_surface_create(format, width, height) end

--- Binding for `cairo_image_surface_create_from_png`.
---@param filename string
---@return cairo_surface_t
function cairo_image_surface_create_from_png(filename) end

--- Binding for `cairo_image_surface_get_format`.
---@param surface cairo_surface_t
---@return cairo_format_t
function cairo_image_surface_get_format(surface) end

--- Binding for `cairo_image_surface_get_height`.
---@param surface cairo_surface_t
---@return integer
function cairo_image_surface_get_height(surface) end

--- Binding for `cairo_image_surface_get_stride`.
---@param surface cairo_surface_t
---@return integer
function cairo_image_surface_get_stride(surface) end

--- Binding for `cairo_image_surface_get_width`.
---@param surface cairo_surface_t
---@return integer
function cairo_image_surface_get_width(surface) end

--- Binding for `cairo_in_fill`.
---@param cr cairo_t
---@param x number
---@param y number
---@return cairo_bool_t
function cairo_in_fill(cr, x, y) end

--- Binding for `cairo_in_stroke`.
---@param cr cairo_t
---@param x number
---@param y number
---@return cairo_bool_t
function cairo_in_stroke(cr, x, y) end

--- Binding for `cairo_line_to`.
---@param cr cairo_t
---@param x number
---@param y number
function cairo_line_to(cr, x, y) end

--- Binding for `cairo_mask`.
---@param cr cairo_t
---@param pattern cairo_pattern_t
function cairo_mask(cr, pattern) end

--- Binding for `cairo_mask_surface`.
---@param cr cairo_t
---@param surface cairo_surface_t
---@param surface_x number
---@param surface_y number
function cairo_mask_surface(cr, surface, surface_x, surface_y) end

--- Binding for `cairo_matrix_init`.
---@param matrix cairo_matrix_t
---@param xx number
---@param yx number
---@param xy number
---@param yy number
---@param x0 number
---@param y0 number
function cairo_matrix_init(matrix, xx, yx, xy, yy, x0, y0) end

--- Binding for `cairo_matrix_init_identity`.
---@param matrix cairo_matrix_t
function cairo_matrix_init_identity(matrix) end

--- Binding for `cairo_matrix_init_rotate`.
---@param matrix cairo_matrix_t
---@param radians number
function cairo_matrix_init_rotate(matrix, radians) end

--- Binding for `cairo_matrix_init_scale`.
---@param matrix cairo_matrix_t
---@param sx number
---@param sy number
function cairo_matrix_init_scale(matrix, sx, sy) end

--- Binding for `cairo_matrix_init_translate`.
---@param matrix cairo_matrix_t
---@param tx number
---@param ty number
function cairo_matrix_init_translate(matrix, tx, ty) end

--- Binding for `cairo_matrix_invert`.
---@param matrix cairo_matrix_t
---@return cairo_status_t
function cairo_matrix_invert(matrix) end

--- Binding for `cairo_matrix_multiply`.
---@param result cairo_matrix_t
---@param a cairo_matrix_t
---@param b cairo_matrix_t
function cairo_matrix_multiply(result, a, b) end

--- Binding for `cairo_matrix_rotate`.
---@param matrix cairo_matrix_t
---@param radians number
function cairo_matrix_rotate(matrix, radians) end

--- Binding for `cairo_matrix_scale`.
---@param matrix cairo_matrix_t
---@param sx number
---@param sy number
function cairo_matrix_scale(matrix, sx, sy) end

--- Binding for `cairo_matrix_translate`.
---@param matrix cairo_matrix_t
---@param tx number
---@param ty number
function cairo_matrix_translate(matrix, tx, ty) end

--- Binding for `cairo_mesh_pattern_begin_patch`.
---@param pattern cairo_pattern_t
function cairo_mesh_pattern_begin_patch(pattern) end

--- Binding for `cairo_mesh_pattern_curve_to`.
---@param pattern cairo_pattern_t
---@param x1 number
---@param y1 number
---@param x2 number
---@param y2 number
---@param x3 number
---@param y3 number
function cairo_mesh_pattern_curve_to(pattern, x1, y1, x2, y2, x3, y3) end

--- Binding for `cairo_mesh_pattern_end_patch`.
---@param pattern cairo_pattern_t
function cairo_mesh_pattern_end_patch(pattern) end

--- Binding for `cairo_mesh_pattern_get_path`.
---@param pattern cairo_pattern_t
---@param patch_num integer
---@return cairo_path_t
function cairo_mesh_pattern_get_path(pattern, patch_num) end

--- Binding for `cairo_mesh_pattern_line_to`.
---@param pattern cairo_pattern_t
---@param x number
---@param y number
function cairo_mesh_pattern_line_to(pattern, x, y) end

--- Binding for `cairo_mesh_pattern_move_to`.
---@param pattern cairo_pattern_t
---@param x number
---@param y number
function cairo_mesh_pattern_move_to(pattern, x, y) end

--- Binding for `cairo_mesh_pattern_set_control_point`.
---@param pattern cairo_pattern_t
---@param point_num integer
---@param x number
---@param y number
function cairo_mesh_pattern_set_control_point(pattern, point_num, x, y) end

--- Binding for `cairo_mesh_pattern_set_corner_color_rgb`.
---@param pattern cairo_pattern_t
---@param corner_num integer
---@param red number
---@param green number
---@param blue number
function cairo_mesh_pattern_set_corner_color_rgb(pattern, corner_num, red, green, blue) end

--- Binding for `cairo_mesh_pattern_set_corner_color_rgba`.
---@param pattern cairo_pattern_t
---@param corner_num integer
---@param red number
---@param green number
---@param blue number
---@param alpha number
function cairo_mesh_pattern_set_corner_color_rgba(pattern, corner_num, red, green, blue, alpha) end

--- Binding for `cairo_move_to`.
---@param cr cairo_t
---@param x number
---@param y number
function cairo_move_to(cr, x, y) end

--- Binding for `cairo_new_path`.
---@param cr cairo_t
function cairo_new_path(cr) end

--- Binding for `cairo_new_sub_path`.
---@param cr cairo_t
function cairo_new_sub_path(cr) end

--- Binding for `cairo_paint`.
---@param cr cairo_t
function cairo_paint(cr) end

--- Binding for `cairo_paint_with_alpha`.
---@param cr cairo_t
---@param alpha number
function cairo_paint_with_alpha(cr, alpha) end

--- Binding for `cairo_path_destroy`.
---@param path cairo_path_t
function cairo_path_destroy(path) end

--- Binding for `cairo_pattern_add_color_stop_rgb`.
---@param pattern cairo_pattern_t
---@param offset number
---@param red number
---@param green number
---@param blue number
function cairo_pattern_add_color_stop_rgb(pattern, offset, red, green, blue) end

--- Binding for `cairo_pattern_add_color_stop_rgba`.
---@param pattern cairo_pattern_t
---@param offset number
---@param red number
---@param green number
---@param blue number
---@param alpha number
function cairo_pattern_add_color_stop_rgba(pattern, offset, red, green, blue, alpha) end

--- Binding for `cairo_pattern_create_for_surface`.
---@param surface cairo_surface_t
---@return cairo_pattern_t
function cairo_pattern_create_for_surface(surface) end

--- Binding for `cairo_pattern_create_linear`.
---@param x0 number
---@param y0 number
---@param x1 number
---@param y1 number
---@return cairo_pattern_t
function cairo_pattern_create_linear(x0, y0, x1, y1) end

--- Binding for `cairo_pattern_create_mesh`.
---@return cairo_pattern_t
function cairo_pattern_create_mesh() end

--- Binding for `cairo_pattern_create_radial`.
---@param cx0 number
---@param cy0 number
---@param radius0 number
---@param cx1 number
---@param cy1 number
---@param radius1 number
---@return cairo_pattern_t
function cairo_pattern_create_radial(cx0, cy0, radius0, cx1, cy1, radius1) end

--- Binding for `cairo_pattern_create_rgb`.
---@param red number
---@param green number
---@param blue number
---@return cairo_pattern_t
function cairo_pattern_create_rgb(red, green, blue) end

--- Binding for `cairo_pattern_create_rgba`.
---@param red number
---@param green number
---@param blue number
---@param alpha number
---@return cairo_pattern_t
function cairo_pattern_create_rgba(red, green, blue, alpha) end

--- Binding for `cairo_pattern_destroy`.
---@param pattern cairo_pattern_t
function cairo_pattern_destroy(pattern) end

--- Binding for `cairo_pattern_get_extend`.
---@param pattern cairo_pattern_t
---@return cairo_extend_t
function cairo_pattern_get_extend(pattern) end

--- Binding for `cairo_pattern_get_filter`.
---@param pattern cairo_pattern_t
---@return cairo_filter_t
function cairo_pattern_get_filter(pattern) end

--- Binding for `cairo_pattern_get_matrix`.
---@param pattern cairo_pattern_t
---@param matrix cairo_matrix_t
function cairo_pattern_get_matrix(pattern, matrix) end

--- Binding for `cairo_pattern_get_reference_count`.
---@param pattern cairo_pattern_t
---@return integer
function cairo_pattern_get_reference_count(pattern) end

--- Binding for `cairo_pattern_get_type`.
---@param pattern cairo_pattern_t
---@return cairo_pattern_type_t
function cairo_pattern_get_type(pattern) end

--- Binding for `cairo_pattern_get_user_data`.
---@param pattern cairo_pattern_t
---@param key cairo_user_data_key_t
---@return userdata
function cairo_pattern_get_user_data(pattern, key) end

--- Binding for `cairo_pattern_reference`.
---@param pattern cairo_pattern_t
---@return cairo_pattern_t
function cairo_pattern_reference(pattern) end

--- Binding for `cairo_pattern_set_extend`.
---@param pattern cairo_pattern_t
---@param extend cairo_extend_t
function cairo_pattern_set_extend(pattern, extend) end

--- Binding for `cairo_pattern_set_filter`.
---@param pattern cairo_pattern_t
---@param filter cairo_filter_t
function cairo_pattern_set_filter(pattern, filter) end

--- Binding for `cairo_pattern_set_matrix`.
---@param pattern cairo_pattern_t
---@param matrix cairo_matrix_t
function cairo_pattern_set_matrix(pattern, matrix) end

--- Binding for `cairo_pattern_status`.
---@param pattern cairo_pattern_t
---@return cairo_status_t
function cairo_pattern_status(pattern) end

--- Binding for `cairo_pop_group`.
---@param cr cairo_t
---@return cairo_pattern_t
function cairo_pop_group(cr) end

--- Binding for `cairo_pop_group_to_source`.
---@param cr cairo_t
function cairo_pop_group_to_source(cr) end

--- Binding for `cairo_push_group`.
---@param cr cairo_t
function cairo_push_group(cr) end

--- Binding for `cairo_push_group_with_content`.
---@param cr cairo_t
---@param content cairo_content_t
function cairo_push_group_with_content(cr, content) end

--- Binding for `cairo_rectangle`.
---@param cr cairo_t
---@param x number
---@param y number
---@param width number
---@param height number
function cairo_rectangle(cr, x, y, width, height) end

--- Binding for `cairo_rectangle_list_destroy`.
---@param rectangle_list cairo_rectangle_list_t
function cairo_rectangle_list_destroy(rectangle_list) end

--- Binding for `cairo_reference`.
---@param cr cairo_t
---@return cairo_t
function cairo_reference(cr) end

--- Binding for `cairo_rel_curve_to`.
---@param cr cairo_t
---@param dx1 number
---@param dy1 number
---@param dx2 number
---@param dy2 number
---@param dx3 number
---@param dy3 number
function cairo_rel_curve_to(cr, dx1, dy1, dx2, dy2, dx3, dy3) end

--- Binding for `cairo_rel_line_to`.
---@param cr cairo_t
---@param dx number
---@param dy number
function cairo_rel_line_to(cr, dx, dy) end

--- Binding for `cairo_rel_move_to`.
---@param cr cairo_t
---@param dx number
---@param dy number
function cairo_rel_move_to(cr, dx, dy) end

--- Binding for `cairo_reset_clip`.
---@param cr cairo_t
function cairo_reset_clip(cr) end

--- Binding for `cairo_restore`.
---@param cr cairo_t
function cairo_restore(cr) end

--- Binding for `cairo_rotate`.
---@param cr cairo_t
---@param angle number
function cairo_rotate(cr, angle) end

--- Binding for `cairo_save`.
---@param cr cairo_t
function cairo_save(cr) end

--- Binding for `cairo_scale`.
---@param cr cairo_t
---@param sx number
---@param sy number
function cairo_scale(cr, sx, sy) end

--- Binding for `cairo_scaled_font_create`.
---@param font_face cairo_font_face_t
---@param font_matrix cairo_matrix_t
---@param ctm cairo_matrix_t
---@param options cairo_font_options_t
---@return cairo_scaled_font_t
function cairo_scaled_font_create(font_face, font_matrix, ctm, options) end

--- Binding for `cairo_scaled_font_destroy`.
---@param scaled_font cairo_scaled_font_t
function cairo_scaled_font_destroy(scaled_font) end

--- Binding for `cairo_scaled_font_extents`.
---@param scaled_font cairo_scaled_font_t
---@param extents cairo_font_extents_t
function cairo_scaled_font_extents(scaled_font, extents) end

--- Binding for `cairo_scaled_font_get_ctm`.
---@param scaled_font cairo_scaled_font_t
---@param ctm cairo_matrix_t
function cairo_scaled_font_get_ctm(scaled_font, ctm) end

--- Binding for `cairo_scaled_font_get_font_face`.
---@param scaled_font cairo_scaled_font_t
---@return cairo_font_face_t
function cairo_scaled_font_get_font_face(scaled_font) end

--- Binding for `cairo_scaled_font_get_font_matrix`.
---@param scaled_font cairo_scaled_font_t
---@param font_matrix cairo_matrix_t
function cairo_scaled_font_get_font_matrix(scaled_font, font_matrix) end

--- Binding for `cairo_scaled_font_get_font_options`.
---@param scaled_font cairo_scaled_font_t
---@param options cairo_font_options_t
function cairo_scaled_font_get_font_options(scaled_font, options) end

--- Binding for `cairo_scaled_font_get_reference_count`.
---@param scaled_font cairo_scaled_font_t
---@return integer
function cairo_scaled_font_get_reference_count(scaled_font) end

--- Binding for `cairo_scaled_font_get_scale_matrix`.
---@param scaled_font cairo_scaled_font_t
---@param scale_matrix cairo_matrix_t
function cairo_scaled_font_get_scale_matrix(scaled_font, scale_matrix) end

--- Binding for `cairo_scaled_font_get_type`.
---@param scaled_font cairo_scaled_font_t
---@return cairo_font_type_t
function cairo_scaled_font_get_type(scaled_font) end

--- Binding for `cairo_scaled_font_get_user_data`.
---@param scaled_font cairo_scaled_font_t
---@param key cairo_user_data_key_t
---@return userdata
function cairo_scaled_font_get_user_data(scaled_font, key) end

--- Binding for `cairo_scaled_font_glyph_extents`.
---@param scaled_font cairo_scaled_font_t
---@param glyphs cairo_glyph_t
---@param num_glyphs integer
---@param extents cairo_text_extents_t
function cairo_scaled_font_glyph_extents(scaled_font, glyphs, num_glyphs, extents) end

--- Binding for `cairo_scaled_font_reference`.
---@param scaled_font cairo_scaled_font_t
---@return cairo_scaled_font_t
function cairo_scaled_font_reference(scaled_font) end

--- Binding for `cairo_scaled_font_status`.
---@param scaled_font cairo_scaled_font_t
---@return cairo_status_t
function cairo_scaled_font_status(scaled_font) end

--- Binding for `cairo_scaled_font_text_extents`.
---@param scaled_font cairo_scaled_font_t
---@param utf8 string
---@param extents cairo_text_extents_t
function cairo_scaled_font_text_extents(scaled_font, utf8, extents) end

--- Binding for `cairo_select_font_face`.
---@param cr cairo_t
---@param family string
---@param slant cairo_font_slant_t
---@param weight cairo_font_weight_t
function cairo_select_font_face(cr, family, slant, weight) end

--- Binding for `cairo_set_antialias`.
---@param cr cairo_t
---@param antialias cairo_antialias_t
function cairo_set_antialias(cr, antialias) end

--- Binding for `cairo_set_fill_rule`.
---@param cr cairo_t
---@param fill_rule cairo_fill_rule_t
function cairo_set_fill_rule(cr, fill_rule) end

--- Binding for `cairo_set_font_face`.
---@param cr cairo_t
---@param font_face cairo_font_face_t
function cairo_set_font_face(cr, font_face) end

--- Binding for `cairo_set_font_matrix`.
---@param cr cairo_t
---@param matrix cairo_matrix_t
function cairo_set_font_matrix(cr, matrix) end

--- Binding for `cairo_set_font_options`.
---@param cr cairo_t
---@param options cairo_font_options_t
function cairo_set_font_options(cr, options) end

--- Binding for `cairo_set_font_size`.
---@param cr cairo_t
---@param size number
function cairo_set_font_size(cr, size) end

--- Binding for `cairo_set_line_cap`.
---@param cr cairo_t
---@param line_cap cairo_line_cap_t
function cairo_set_line_cap(cr, line_cap) end

--- Binding for `cairo_set_line_join`.
---@param cr cairo_t
---@param line_join cairo_line_join_t
function cairo_set_line_join(cr, line_join) end

--- Binding for `cairo_set_line_width`.
---@param cr cairo_t
---@param width number
function cairo_set_line_width(cr, width) end

--- Binding for `cairo_set_matrix`.
---@param cr cairo_t
---@param matrix cairo_matrix_t
function cairo_set_matrix(cr, matrix) end

--- Binding for `cairo_set_miter_limit`.
---@param cr cairo_t
---@param limit number
function cairo_set_miter_limit(cr, limit) end

--- Binding for `cairo_set_operator`.
---@param cr cairo_t
---@param op cairo_operator_t
function cairo_set_operator(cr, op) end

--- Binding for `cairo_set_scaled_font`.
---@param cr cairo_t
---@param scaled_font cairo_scaled_font_t
function cairo_set_scaled_font(cr, scaled_font) end

--- Binding for `cairo_set_source`.
---@param cr cairo_t
---@param source cairo_pattern_t
function cairo_set_source(cr, source) end

--- Binding for `cairo_set_source_rgb`.
---@param cr cairo_t
---@param red number
---@param green number
---@param blue number
function cairo_set_source_rgb(cr, red, green, blue) end

--- Binding for `cairo_set_source_rgba`.
---@param cr cairo_t
---@param red number
---@param green number
---@param blue number
---@param alpha number
function cairo_set_source_rgba(cr, red, green, blue, alpha) end

--- Binding for `cairo_set_source_surface`.
---@param cr cairo_t
---@param surface cairo_surface_t
---@param x number
---@param y number
function cairo_set_source_surface(cr, surface, x, y) end

--- Binding for `cairo_set_tolerance`.
---@param cr cairo_t
---@param tolerance number
function cairo_set_tolerance(cr, tolerance) end

--- Binding for `cairo_show_glyphs`.
---@param cr cairo_t
---@param glyphs cairo_glyph_t
---@param num_glyphs integer
function cairo_show_glyphs(cr, glyphs, num_glyphs) end

--- Binding for `cairo_show_page`.
---@param cr cairo_t
function cairo_show_page(cr) end

--- Binding for `cairo_show_text`.
---@param cr cairo_t
---@param utf8 string
function cairo_show_text(cr, utf8) end

--- Binding for `cairo_show_text_glyphs`.
---@param cr cairo_t
---@param utf8 string
---@param utf8_len integer
---@param glyphs cairo_glyph_t
---@param num_glyphs integer
---@param clusters cairo_text_cluster_t
---@param num_clusters integer
---@param cluster_flags cairo_text_cluster_flags_t
function cairo_show_text_glyphs(cr, utf8, utf8_len, glyphs, num_glyphs, clusters, num_clusters, cluster_flags) end

--- Binding for `cairo_status`.
---@param cr cairo_t
---@return cairo_status_t
function cairo_status(cr) end

--- Binding for `cairo_status_to_string`.
---@param status cairo_status_t
---@return string
function cairo_status_to_string(status) end

--- Binding for `cairo_stroke`.
---@param cr cairo_t
function cairo_stroke(cr) end

--- Binding for `cairo_stroke_preserve`.
---@param cr cairo_t
function cairo_stroke_preserve(cr) end

--- Binding for `cairo_surface_copy_page`.
---@param surface cairo_surface_t
function cairo_surface_copy_page(surface) end

--- Binding for `cairo_surface_create_for_rectangle`.
---@param target cairo_surface_t
---@param x number
---@param y number
---@param width number
---@param height number
---@return cairo_surface_t
function cairo_surface_create_for_rectangle(target, x, y, width, height) end

--- Binding for `cairo_surface_create_similar`.
---@param other cairo_surface_t
---@param content cairo_content_t
---@param width integer
---@param height integer
---@return cairo_surface_t
function cairo_surface_create_similar(other, content, width, height) end

--- Binding for `cairo_surface_destroy`.
---@param surface cairo_surface_t
function cairo_surface_destroy(surface) end

--- Binding for `cairo_surface_finish`.
---@param surface cairo_surface_t
function cairo_surface_finish(surface) end

--- Binding for `cairo_surface_flush`.
---@param surface cairo_surface_t
function cairo_surface_flush(surface) end

--- Binding for `cairo_surface_get_content`.
---@param surface cairo_surface_t
---@return cairo_content_t
function cairo_surface_get_content(surface) end

--- Binding for `cairo_surface_get_font_options`.
---@param surface cairo_surface_t
---@param options cairo_font_options_t
function cairo_surface_get_font_options(surface, options) end

--- Binding for `cairo_surface_get_reference_count`.
---@param surface cairo_surface_t
---@return integer
function cairo_surface_get_reference_count(surface) end

--- Binding for `cairo_surface_get_type`.
---@param surface cairo_surface_t
---@return cairo_surface_type_t
function cairo_surface_get_type(surface) end

--- Binding for `cairo_surface_get_user_data`.
---@param surface cairo_surface_t
---@param key cairo_user_data_key_t
---@return userdata
function cairo_surface_get_user_data(surface, key) end

--- Binding for `cairo_surface_has_show_text_glyphs`.
---@param surface cairo_surface_t
---@return cairo_bool_t
function cairo_surface_has_show_text_glyphs(surface) end

--- Binding for `cairo_surface_mark_dirty`.
---@param surface cairo_surface_t
function cairo_surface_mark_dirty(surface) end

--- Binding for `cairo_surface_mark_dirty_rectangle`.
---@param surface cairo_surface_t
---@param x integer
---@param y integer
---@param width integer
---@param height integer
function cairo_surface_mark_dirty_rectangle(surface, x, y, width, height) end

--- Binding for `cairo_surface_reference`.
---@param surface cairo_surface_t
---@return cairo_surface_t
function cairo_surface_reference(surface) end

--- Binding for `cairo_surface_set_device_offset`.
---@param surface cairo_surface_t
---@param x_offset number
---@param y_offset number
function cairo_surface_set_device_offset(surface, x_offset, y_offset) end

--- Binding for `cairo_surface_set_device_scale`.
---@param surface cairo_surface_t
---@param x_scale number
---@param y_scale number
function cairo_surface_set_device_scale(surface, x_scale, y_scale) end

--- Binding for `cairo_surface_set_fallback_resolution`.
---@param surface cairo_surface_t
---@param x_pixels_per_inch number
---@param y_pixels_per_inch number
function cairo_surface_set_fallback_resolution(surface, x_pixels_per_inch, y_pixels_per_inch) end

--- Binding for `cairo_surface_show_page`.
---@param surface cairo_surface_t
function cairo_surface_show_page(surface) end

--- Binding for `cairo_surface_status`.
---@param surface cairo_surface_t
---@return cairo_status_t
function cairo_surface_status(surface) end

--- Binding for `cairo_surface_write_to_png`.
---@param surface cairo_surface_t
---@param filename string
---@return cairo_status_t
function cairo_surface_write_to_png(surface, filename) end

--- Binding for `cairo_text_cluster_allocate`.
---@param num_clusters integer
---@return cairo_text_cluster_t
function cairo_text_cluster_allocate(num_clusters) end

--- Binding for `cairo_text_cluster_free`.
---@param clusters cairo_text_cluster_t
function cairo_text_cluster_free(clusters) end

--- Binding for `cairo_text_extents`.
---@param cr cairo_t
---@param utf8 string
---@param extents cairo_text_extents_t
function cairo_text_extents(cr, utf8, extents) end

--- Binding for `cairo_text_hp_delete_fonts`.
function cairo_text_hp_delete_fonts() end

--- Binding for `cairo_text_path`.
---@param cr cairo_t
---@param utf8 string
function cairo_text_path(cr, utf8) end

--- Binding for `cairo_toy_font_face_create`.
---@param family string
---@param slant cairo_font_slant_t
---@param weight cairo_font_weight_t
---@return cairo_font_face_t
function cairo_toy_font_face_create(family, slant, weight) end

--- Binding for `cairo_toy_font_face_get_family`.
---@param font_face cairo_font_face_t
---@return string
function cairo_toy_font_face_get_family(font_face) end

--- Binding for `cairo_toy_font_face_get_slant`.
---@param font_face cairo_font_face_t
---@return cairo_font_slant_t
function cairo_toy_font_face_get_slant(font_face) end

--- Binding for `cairo_toy_font_face_get_weight`.
---@param font_face cairo_font_face_t
---@return cairo_font_weight_t
function cairo_toy_font_face_get_weight(font_face) end

--- Binding for `cairo_transform`.
---@param cr cairo_t
---@param matrix cairo_matrix_t
function cairo_transform(cr, matrix) end

--- Binding for `cairo_translate`.
---@param cr cairo_t
---@param tx number
---@param ty number
function cairo_translate(cr, tx, ty) end

--- Binding for `cairo_user_font_face_create`.
---@return cairo_font_face_t
function cairo_user_font_face_create() end

--- Binding for `cairo_version`.
---@return integer
function cairo_version() end

--- Binding for `cairo_version_string`.
---@return string
function cairo_version_string() end
