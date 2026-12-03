# Lion King's hall artwork

Created with the built-in `image_gen.imagegen` tool through the `imagegen` skill.
No API/CLI fallback was used. Both original generated PNGs are preserved in this
directory; Godot handles their crop region and game scale without modifying them.

- `hall.png`: cathedral background, 1619 × 971, opaque.
- `lion_king.png`: isolated boss, 1122 × 1402, true alpha transparency.
- `gate_1.png` through `gate_4.png`, `step.png`, `stone_sword.png`: deterministic
  pixel art authored by `../gen_level5.py` for the exact gameplay geometry.
- Scene: `../../level_5.tscn`.
- Actual rendered previews: `../../artifacts/level5/`.

## Final background prompt

Use case: stylized-concept. Asset type: production background art for a 2D SIDE VIEW pixel-art platformer boss arena. Create a lavish royal cathedral throne hall inspired by classic 32-bit fantasy pixel-art games, panoramic 5:3 landscape composition, 1600x960. NO characters, NO monsters, NO text, NO UI, NO weapon, NO lasers. Orthographic elevation camera, not isometric: all playable floor edges perfectly horizontal. The central 60% is a deep, tall open fighting hall, with pointed Gothic vaults, carved sandstone pillars, gorgeous jewel-colored stained glass windows, burgundy velvet drapes, gilded lion heraldry, a gold candle chandelier in the upper center, a distant small throne in the back, weathered dark purple and warm brown masonry, elaborate gold tracery. Four corner terraces: top-left and top-right projecting stone balconies at exactly 33% image height, bottom-left and bottom-right terraces at exactly 87% image height. Each corner has a large EMPTY shadowy door arch resting on the terrace, NO door leaf, with architectural gold ornament. Keep side balconies confined to outer 20% each, with open center. Main continuous central arena floor at exactly 87% image height, wide warm stone slabs with subtle red and gold carpet motif, cross section visible in bottom 13%. Keep all actual terrain/platform tops horizontal; perspective only in distant decor. Lower sides are the ends of the main arena floor. Camera sees the entire hall symmetrically. Golden candlelight, shafts of amber stained-glass light, luminous but readable dark background behind playable sprites, impressive handcrafted pixel clusters, crisp edges, sophisticated rich texture. No night sky, no outside landscape, no fake screenshot overlay. Center arena must remain uncluttered enough for combat.

## Final boss prompt

Use case: stylized-concept. Asset type: a single production game sprite on TRUE TRANSPARENT background. Full-body regal LION KING boss for a 2D side-view 32-bit pixel-art platformer. One character only, no sprite sheet, no text. Imposing muscular anthropomorphic lion with enormous flowing burgundy/crimson mane, golden tawny fur, a proud lion muzzle, pointed fangs, glowing amber eyes, ornate gold crown with ruby gems, gilded dark steel shoulder armor and vambraces, deep red royal loincloth, powerful clawed paws and digitigrade hind legs, long tail with red tuft. Face toward the LEFT in three-quarter side profile, ready-to-fight slightly crouched battle stance, both feet at same baseline, full tail in frame, whole crown visible, no cropping. The lion is a beast monarch, not human. Very clear silhouette, expressive menacing face, gorgeous gold trim and small material highlights. High-quality crisp deliberate pixel art with restrained hard-edged clusters, approximately 128x160 logical sprite pixels rendered enlarged. No ground plane, no shadow beneath, no halo, no light shield, no aura, no effects, no surrounding scenery. Actual alpha transparency; isolate the entire character with generous transparent margins.
