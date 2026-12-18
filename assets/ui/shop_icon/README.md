# SHOP icon (basket), stud style, 15-12

- `shop_basket.py` editable drawing (256 units). Accent = ramp `blue` (handle + rim band).
- `svg/` smooth and stud (55% relief) SVGs, blue and grape accent. Same paths, only the stud layer and one ramp swap differ.
- `png/` transparent PNGs at 32, 64, 256, 1024 (`basket_smooth*`, `basket_stud*`, `*_grape`).
- `proof_blue.png`, `proof_grape.png` smooth vs studs at 256/64/32 on dark and light.
- `render_png.py` (headless Edge, no rsvg needed), `make_proof.py`.

Regenerate (from `roblox-stud-icons`):

    py -3.9 scripts/draw.py --collection ../assets/ui/shop_icon/shop_basket.py --styles smooth,stud --out OUT
    py -3.9 scripts/draw.py --collection ../assets/ui/shop_icon/shop_basket.py --styles smooth,stud --swap blue=grape --out OUT_GRAPE
    py -3 render_png.py PNG_DIR basket_smooth=OUT/smooth/svg/shop-basket.svg basket_stud=OUT/stud/svg/shop-basket.svg
