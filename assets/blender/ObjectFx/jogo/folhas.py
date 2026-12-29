# Junta os quadros de texturas.py: py -3.13 folhas.py <pasta dos quadros> <saida>
import sys; from PIL import Image
T,J=sys.argv[1:]
a=Image.new("RGBA",(512,512)); [a.paste(Image.open(f"{T}/po{i}.png"),((i%2)*256,(i//2)*256)) for i in range(4)]; a.save(f"{J}/Po_2x2.png")
b=Image.new("RGBA",(512,512)); [b.paste(Image.open(f"{T}/fogo{i:02d}.png").resize((128,128),3),((i%4)*128,(i//4)*128)) for i in range(16)]; b.save(f"{J}/Fogo_4x4.png")
c=Image.new("RGBA",(1024,512),(90,140,200,255)); c.alpha_composite(a,(0,0)); c.alpha_composite(b,(512,0)); c.save(f"{T}/ver.png")
