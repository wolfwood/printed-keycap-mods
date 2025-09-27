use <../trackpoint_notch.scad>;
include <../settings.scad>;
use <../util/printable.scad>;
use <../util/key-table.scad>;
use <../util/marks.scad>;

use <DES-bindings/unsculpted.scad>;
use <DES-bindings/chord.scad>;


profile = "DES-uLP";

prerendered=false;
rawdir = "things/raw";
format = "3mf";


// only deviations need to be listed
key_table = [
             // type       mirror rotate  flip  base
             //["R2L",     true,  false, true,  ""],
             ["R2R",       true,  false, false, "R2L"],
             ["R3R",       true,  false, false, "R3L"],
             ["R4R",       true,  false, false, "R4L"],
             ];


module DES(type="R3"){
  if(prerendered){
    DES_prerendered(type);
  } else {
    DES_from_source(type);
  }

}

module DES_from_source(type="R3"){
  $fn=60;

  _homing = is_homing_key(type, key_table);
  _base = base_key(type, key_table);
  homing = _homing && _base == "R3" ? false : _homing;
  base = _homing && _base == "R3" ? "R3-homing" : _base;


  rotate([0,0, rotate_key(type, key_table) && !raw() ? 180 : 0])
    mirror([mirror_key(type, key_table) ? 1 : 0, 0, 0]) {
    if (name2id_chord(base) != -1) {
      chord_key(base, homing=homing);
    } else if (name2id_unsculpted(base) != -1) {
      unsculpted_key(base, homing=homing);
    } else {
      assert(false, str("unrecognized ", profile, " keycap type: ", type, " base: ", base));
    }
  }
}

module DES_prerendered(type){
  import(str("../", rawdir, "/", profile, "/", pretrackpoint_key(type, key_table), ".", format));
}

function lookup_sculpt(type) =
  let(invert = rotate_key(type, key_table) ? -1 : 1,
      type = base_key(type, key_table))
  name2id_unsculpted(type) >= 0 ? invert * lookup_unsculpted_sculpt(type):
  name2id_chord(type) >= 0 ? invert * lookup_chord_sculpt(type) :
  assert(false, str("invalid ", profile, " key type: ", type));

function lookup_width(type) =
  let(type = base_key(type, key_table))
  name2id_unsculpted(type) >= 0 ? lookup_unsculpted_width(type) :
  name2id_chord(type) >= 0 ? lookup_chord_width(type) :
  assert(false, str("invalid ", profile, " key type: ", type));

function lookup_height(type) =
  let(type = base_key(type, key_table))
  name2id_unsculpted(type) >= 0 ? lookup_unsculpted_height(type) :
  name2id_chord(type) >= 0 ? lookup_chord_height(type) :
  assert(false, str("invalid ", profile, " key type: ", type));

function lookup_topthickness(type) =
  let(type = base_key(type, key_table))
  name2id_unsculpted(type) >= 0 ? lookup_unsculpted_topthickness() :
  name2id_chord(type) >= 0 ? lookup_chord_topthickness() :
  assert(false, str("invalid ", profile, " key type: ", type));

function lookup_top_width_diff(type) =
  let(type = base_key(type, key_table))
  name2id_unsculpted(type) >= 0 ? lookup_unsculpted_top_width_diff(type) :
  name2id_chord(type) >= 0 ? lookup_chord_top_width_diff(type) :
  assert(false, str("invalid ", profile, " key type: ", type));

module printable(type, trim=true, noop=false, flip) {
  width = lookup_width(type);
  height = lookup_height(type);
  top_width_diff = lookup_top_width_diff(type);
  top = lookup_topthickness(type);
  a = atan((height-top)/top_width_diff);

  should_flip = is_undef(flip) ? flip_key(type, key_table) : flip;
  row = key_row(type, key_table);

  _printable_choc(
                  // anywhere between 45 and 60 is reasonable, but I was happiest with 50 or 55
                  angle = 50,
                  surface_contact = 1.5,
                  surface_contact_stem = .75,
                  // add .89 for some reason?
                  width = width + 0.89,
                  stem_depth = 1.4,
                  sculpt_compensate = lookup_sculpt(type),
                  type = type,
                  flip = should_flip,
                  trim = trim,
                  noop = noop)
    id_marks(marks = row,
             width = width/2 -.4,
             d = 0.5,
             a=a,
             z = 0.4,
             left = !should_flip,
             noop = noop)
    children();
}


//keycap = "R4R";

index = true;
lateral = true;

// for trackpoint keys, the notch facing up gives a cleaner notch,
// but notch facing down gives a cleaner lateral chording edge
// prioritize keycap surface over notch
function notch_up(key, table) =
  let(left_notch = $x < 0)
  !is_lateral_key(key, table)
  ? left_notch
  : flip_key(key, table);

function raw() = !is_undef(raw) && raw;

tp_caps = lateral ? index
  ? ["R2L", "R3L", "R2R", "R3R"]
  : ["R2R", "R3R", "R2", "R3"]
  : ["R2", "R3", "R2", "R3"];


if (is_undef(keycap)) {
  let(x_spacing = is_list(grid_spacing) ? grid_spacing.x : grid_spacing,
      y_spacing = is_list(grid_spacing) ? grid_spacing.y : grid_spacing,
      stagger = is_undef(grid_stagger) ? 0 : grid_stagger ? y_spacing/2 : 0) {

    if (is_undef(tpkey) || tpkey == "R2-near")
      let(keycap = tp_caps[0], $x=1,$y=-1)
        translate(is_undef(tpkey) ? [0,y_spacing,0] : [0, 0, 0])
        printable(keycap, noop=raw(), flip = notch_up(keycap, key_table)) trackpoint_notch() DES(keycap);

    if (is_undef(tpkey) || tpkey == "R3-homing")
      let(keycap = tp_caps[1], $x=1,$y=1)
        printable(keycap, noop=raw(), flip = notch_up(keycap, key_table)) trackpoint_notch() DES(keycap);

    if (is_undef(tpkey) || tpkey == "R2-far")
      let(keycap = tp_caps[2], $x=-1,$y=-1)
        translate(is_undef(tpkey) ? [x_spacing,stagger+y_spacing,0] : [0, 0, 0])
        printable(keycap, noop=raw(), flip = notch_up(keycap, key_table)) trackpoint_notch() DES(keycap);

    if (is_undef(tpkey) || tpkey == "R3")
      let(keycap = tp_caps[3], $x=-1,$y=1)
        translate(is_undef(tpkey) ? [x_spacing,stagger,0] : [0, 0, 0])
        printable(keycap, noop=raw(), flip = notch_up(keycap, key_table)) trackpoint_notch() DES(keycap);
  }
} else {
  if(is_trackpoint_key(keycap, key_table)) {
    let($x=trackpoint_key_x(keycap, key_table), $y=trackpoint_key_y(keycap, key_table))
      printable(keycap, noop=raw(), flip=notch_up(keycap, key_table))
      trackpoint_notch()
      DES(keycap);
  } else {
    printable(keycap, noop=raw())
      DES(keycap);
  }
}
