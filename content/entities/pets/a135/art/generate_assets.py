from math import exp, hypot
from pathlib import Path

from PIL import Image, ImageDraw

ART = Path(__file__).resolve().parent


def field(name, size, sample):
    image = Image.new("RGBA", size)
    pixels = []
    for y in range(size[1]):
        for x in range(size[0]):
            r, g, b, alpha = sample((x + 0.5) / size[0] * 2 - 1,
                                     (y + 0.5) / size[1] * 2 - 1)
            pixels.append((r, g, b, round(max(0, min(1, alpha)) * 255)))
    image.putdata(pixels)
    image.save(ART / name, lossless=True)


def generate_shadow():
    field("a135_shadow.webp", (128, 48), lambda x, y:
          (8, 8, 8, 0.42 * exp(-3.6 * (x*x + y*y)) * max(0, 1-hypot(x,y))))


def generate_hover_shadow():
    source = ART.parents[6] / "entities/units/pet/mosquitor/mosquitor_shadow.png"
    shadow = Image.open(source).convert("RGBA").crop((37, 97, 101, 118))
    padded = Image.new("RGBA", (80, 37))
    padded.paste(shadow, (8, 8))
    padded.save(ART / "a135_hover_shadow.webp", lossless=True)


def generate_charge_dot():
    size, supersample = 64, 4
    image = Image.new("RGBA", (size*supersample, size*supersample))
    pixels = []
    for y in range(image.height):
        for x in range(image.width):
            radius = hypot((x+0.5)/image.width*2-1, (y+0.5)/image.height*2-1)
            edge = max(0, min(1, (radius-0.44)/0.20))
            core = 1-edge*edge*(3-2*edge)
            glow = 0.18*exp(-3.5*radius*radius)*max(0, 1-radius)
            pale = max(0, 1-radius/0.60)**1.5
            color = (round(92+133*pale), round(232+23*pale), round(244+11*pale))
            pixels.append((*color, round((core+glow*(1-core))*255)))
    image.putdata(pixels)
    image.resize((size, size), Image.Resampling.LANCZOS).save(ART / "a135_charge_dot.webp", lossless=True)


def generate_sniper():
    scale = 4
    sniper = Image.new("RGBA", (192*scale, 96*scale))
    d = ImageDraw.Draw(sniper)
    ink, dark, main, light = "#11191c", "#4f929b", "#87cbd1", "#bff4f2"

    def shape(points, fill, width=3.3):
        pts = [(round(x*scale), round(y*scale)) for x, y in points]
        d.polygon(pts, fill=fill)
        if width:
            d.line(pts + [pts[0]], fill=ink, width=round(width*scale), joint="curve")

    def stroke(points, fill, width):
        d.line([(round(x*scale), round(y*scale)) for x,y in points],
               fill=fill, width=round(width*scale), joint="curve")

    shape([(102,35),(122,33),(148,34),(169,33),(179,36),(180,43),
           (164,46),(141,44),(118,46),(102,44)], main, 3.8)
    shape([(113,41),(145,41),(172,39),(179,42),(164,45),(121,44)], dark, 0)
    stroke([(119,36),(143,36),(163,35),(173,37)], light, 1.9)
    stroke([(132,42),(151,42)], "#a5e5e8", 1.0)
    shape([(170,34),(178,31),(182,33),(186,37),(185,44),(180,48),
           (171,46),(168,41)], main, 3.5)
    shape([(171,41),(184,39),(183,44),(179,47),(172,44)], dark, 0)
    stroke([(172,35),(177,33),(181,35)], light, 1.6)
    stroke([(182,37),(184,39),(183,43)], "#d2faf5", 1.8)

    rifle = Image.open(ART / "pet_weapon.webp").convert("RGBA")
    sniper.alpha_composite(rifle.resize((128*scale,80*scale),
                          Image.Resampling.LANCZOS), (0,12*scale))
    shape([(62,24),(68,23),(68,31),(62,32)], dark, 2.5)
    shape([(85,22),(91,22),(92,29),(85,30)], dark, 2.5)
    shape([(51,19),(55,15),(63,17),(83,15),(89,11),(96,12),
           (102,17),(102,23),(97,27),(90,28),(85,24),(64,26),
           (55,27),(51,23)], main, 3.4)
    shape([(53,22),(63,23),(85,21),(91,24),(99,22),(96,26),
           (90,27),(84,24),(63,25),(55,26)], dark, 0)
    stroke([(55,18),(63,19),(84,17),(90,14),(95,15)], light, 1.8)
    stroke([(65,22),(80,20)], "#afe7e7", 0.9)
    shape([(96,15),(101,18),(101,23),(97,26),(94,23),(94,18)], "#50959f", 1.7)
    shape([(96,17),(99,18),(99,22),(97,24),(95,22)], "#a4e1e3", 0)
    stroke([(96,18),(98,19),(97,21)], "#e1faf3", 1.2)
    stroke([(55,18),(56,24)], "#c3eeeb", 1.5)
    shape([(72,13),(73,11),(79,11),(80,13),(79,16),(73,17)], dark, 2.0)
    stroke([(74,12),(78,12)], "#a5e1df", 1.0)
    sniper.resize((192,96), Image.Resampling.LANCZOS).save(ART / "a135_sniper.webp", lossless=True)


def main():
    field("a135_halo.webp", (128, 128), lambda x, y:
          (126, 244, 255, exp(-7 * (x*x + y*y)) * max(0, 1 - hypot(x, y))))
    field("a135_ring.webp", (128, 128), lambda x, y:
          (190, 253, 255, exp(-((hypot(x, y) - 0.73) / 0.045)**2)))
    field("a135_flash.webp", (128, 96), lambda x, y:
          (220, 255, 255, min(1, exp(-32 * (x*x + y*y)) +
           exp(-abs(y) * 35 - abs(x) * 3) + exp(-abs(x) * 65 - abs(y) * 7))))
    field("a135_tracer.webp", (96, 24), lambda x, y:
          (185, 255, 255, exp(-y*y * 24) * max(0, 1 - abs(x))**0.6))
    generate_shadow()
    generate_hover_shadow()
    generate_charge_dot()

    generate_sniper()

    portrait = Image.new("RGBA", (256,224))
    shadow = Image.open(ART / "a135_shadow.webp").resize((168,52))
    portrait.alpha_composite(shadow, (24,165))
    body = Image.open(ART / "pet_body.webp").resize((144,168), Image.Resampling.LANCZOS)
    portrait.alpha_composite(body, (34,20))
    rifle = Image.open(ART / "pet_weapon.webp").resize((128,80), Image.Resampling.LANCZOS)
    portrait.alpha_composite(rifle, (104,91))
    portrait.save(ART / "a135_portrait.webp", lossless=True)


if __name__ == "__main__":
    main()
