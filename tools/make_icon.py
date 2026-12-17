# Gera o icone do RotaCerta (semaforo sobre fundo escuro) em todas as densidades Android.
from PIL import Image, ImageDraw
import os

def desenhar(tam):
    img = Image.new("RGBA", (tam, tam), (14, 17, 22, 255))
    d = ImageDraw.Draw(img)
    s = tam / 512
    d.rounded_rectangle((150*s, 70*s, 362*s, 442*s), radius=70*s, fill=(30, 36, 46, 255), outline=(60, 70, 86, 255), width=int(6*s))
    for i, cor in enumerate([(239, 68, 68), (245, 179, 1), (34, 197, 94)]):
        cy = (155 + i*100) * s
        r = 40*s
        d.ellipse((256*s-r, cy-r, 256*s+r, cy+r), fill=cor)
    return img

base = "android/app/src/main/res"
dens = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
for nome, tam in dens.items():
    pasta = f"{base}/mipmap-{nome}"
    if os.path.isdir(pasta):
        desenhar(tam * 4).resize((tam, tam), Image.LANCZOS).save(f"{pasta}/ic_launcher.png")

ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
if os.path.isdir(ios):
    for arq in os.listdir(ios):
        if arq.endswith(".png"):
            from PIL import Image as I
            tam = I.open(f"{ios}/{arq}").size[0]
            desenhar(tam * 2).resize((tam, tam), Image.LANCZOS).convert("RGB").save(f"{ios}/{arq}")
print("icone ok")
