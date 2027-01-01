Suska III-T
---
description: The Suska-III-T (Tiny): announced, but never available
status: 200
order: 10
hinweis: The III-T was never released. This page collects what is known about it. If you know more or have photos, please get in touch!
---
The **Suska-III-T** (T = *Tiny*) was meant to become the small counterpart to the III-C. Wolfgang announced it on [experiment-s.de](https://www.experiment-s.de/de/boards/suska-iii-t/) as "in preparation", but it was never available. The photo of the prototype also comes from there.

<!-- Bildquelle: https://www.experiment-s.de/de/boards/suska-iii-t/ (images/suska_3_t.jpg) -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska3t_proto.jpg" width="460" height="345" loading="lazy" title="Prototype of the Suska-III-T" alt="Green circuit board seen from above. In the middle a large square chip labelled Altera Cyclone III, next to it several memory chips. At the bottom five USB sockets and a network socket, at the top five coloured audio jacks, on the left a coin cell and two buttons, on the right a micro SD slot.">
<figcaption>Prototype of the Suska-III-T · Photo: Inventronik</figcaption>
</figure>

## The idea

The III-C recreates almost all the interfaces of an original ST. The III-T was meant to take a different path: instead of the old Atari connectors, it had **five USB ports** and an **Ethernet interface**. In principle, this would have allowed you to connect all modern peripherals.

## Planned features

| | |
|---|---|
| RAM | 128 MB DDR |
| Flash | 32 MB |
| USB | 5 ports |
| Network | Ethernet |
| Memory cards | 2 micro SD slots |
| Sound | sound system with audio codec |
| Other | clock, radio chip, connector for an LCD panel, touch-capable |
| Expansion | connector for an expansion FPGA board |

## Traces in the configware

The older core collection **2K20A** contains two Quartus projects for the board: `Suska-III-T-Core-F` and `Suska-III-T2-Core-F`. The FPGA entered there is a **Cyclone III EP3C40**, a slightly larger chip than the EP3C25 of the III-B. Whether there were two board versions or just two core variants is not known.

## Sources

* [Suska-III-T on experiment-s.de](https://www.experiment-s.de/de/boards/suska-iii-t/) (as of December 2026)
* Configware 2K20A from experiment-s.de: `backend/Altera/Suska-III-T-Core-F/Suska-III-T-Core-F.qsf`
