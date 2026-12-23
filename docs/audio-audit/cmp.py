import subprocess, sys, numpy as np
from audit import a_weight
for f in sys.argv[1:]:
    x=np.frombuffer(subprocess.run(["ffmpeg","-v","error","-i",f,"-f","f32le","-ac","1","-ar","48000","-"],capture_output=True,check=True).stdout,np.float32)
    X=np.abs(np.fft.rfft(x))**2; fr=np.fft.rfftfreq(len(x),1/48000); fr[0]=1
    aw=(X*a_weight(fr)).sum()/X.sum()
    print(f, "dB(A)", round(10*np.log10((x**2).mean()*aw),1), "pico", round(20*np.log10(np.abs(x).max()),1), "<120Hz", round(100*X[fr<120].sum()/X.sum()), "%")
