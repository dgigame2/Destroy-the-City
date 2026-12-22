# Estudo de ondas (20/12)

Vídeos (só frames, sem áudio):
- https://www.youtube.com/watch?v=TglFDDPig7Y
- https://www.youtube.com/watch?v=eubKivZbcjA
- https://www.youtube.com/watch?v=jGxE1soC1hI
- https://www.youtube.com/watch?v=ZngzR7Qd2O0

Estudei os 4 vídeos (frames, sem áudio) e li o config atual da onda.

**Dados que tiro da onda real**

Teahupoo (parede de água):
- A parede é uma face grande e lisa, escura na base, quase vertical.
- O lábio, no topo, se projeta e cai à frente. É o que forma o túnel.
- A espuma não vem do corpo todo. Ela escorre em fios do lábio e se concentra em dois lugares: na crista e na base, onde bate.
- A onda não é simétrica. Um lado quebra antes e a quebra corre ao longo da crista.

Nazaré (onda gigante, vista de drone):
- A onda enche o quadro: uma encosta enorme com fios de espuma descendo a face em linhas paralelas, como veias.
- O colapso é grande e vem em cadeia: uma nuvem branca explode na crista e se espalha, depois a água fica branca e riscada por trás.
- A água puxada para cima da face deixa a superfície do mar embaixo "esticada" antes do impacto.

Tsunami na praia (Koh Ngai):
- Antes da onda chegar, a água recua e some da areia.
- Depois vem como parede de espuma turbulenta, marrom-cinza, que invade o chão, sobe em volta de objetos e arrasta coisas.
- O impacto é o que mais pesa: água carregando entulho e espirrando nos obstáculos.

Ondas em rochas (drone, vista de cima):
- A espuma forma uma malha de bolhas, com rastros brancos que se desfazem em segundos.
- A água volta em retorno (backwash), puxando espuma de volta ao mar.

**Onda atual do Typhoon 16**

É uma malha única (`M_TidalWaveV3`, ~25x14x18 studs) que avança e inclina 30° no fim, com espuma, rastro e respingos pequenos (5 detritos, 9 gotas). Ou seja, é um bloco rígido que só escala e inclina.

**O que mudaria para ter mais impacto**
1. **Antecipação:** a água recua ou "afunda" à frente da onda por ~0,3 s antes dela subir.
2. **Lábio que cai:** a crista cai de verdade, com a ponta do lábio girando mais que o corpo, em vez de só inclinar.
3. **Espuma em fios:** linhas que escorrem pela face da onda, mais espuma na crista e na base.
4. **Colapso em cadeia:** a crista explode em nuvem de spray, que vem com o respingo gigante e o backwash.
5. **Impacto:** onda de espuma no chão que se alarga e recua, mais respingos grandes, detritos reais (reusando os `SkillDebrisMeshes`) e tremida de câmera.

