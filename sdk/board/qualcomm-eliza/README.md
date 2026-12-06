# Qualcomm Eliza

Qualcomm "Eliza" SoC (reported as a Snapdragon 7 Gen 4 class IoT part; the
vendor's device tree names it `qcom,eliza`). Shared options for the handhelds
built on it live in `common.config` and `linux.fragment`.

Eliza is not in mainline Linux yet and the SM8550/SM8750 patch sets in this
tree do not cover it. The kernel is the device vendor's tree,
https://github.com/RetroidPocket/linux, branch `retroidpocket/v7.3`, pinned by
commit in `common.config`. The upstream handheld distribution has no Eliza
device yet.

Audio needs the vendor's AudioReach topology
(https://github.com/RetroidPocket/audioreach-topology, branch
`retroidpocket/v1.0.5`) and ALSA UCM config
(https://github.com/RetroidPocket/alsa-ucm-conf, branch
`retroidpocket/v1.2.16`). Neither is packaged here yet.
