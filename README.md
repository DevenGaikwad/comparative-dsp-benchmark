# Comparative DSP benchmark

**MATLAB Project 36 · DES Pune University**  
An engineering comparison of transform cost, low-pass filter behavior and linear convolution using a controlled input.

![Project 36 architecture with branches for transforms, filtering and convolution](docs/figures/architecture.webp)

## Experimental design

A two-second signal at 2 kHz combines desired 100, 250 and 400 Hz tones, an 800 Hz interferer and seeded Gaussian noise. The experiment changes the transform size, filter implementation or convolution length while keeping the comparison inputs explicit.

| Experiment | Controlled comparison | What the archived output shows |
| --- | --- | --- |
| Transform | Direct DFT matrix application and radix-2 FFT for 64–1,024 points | Both agree numerically. Timing separates DFT matrix construction from reuse of its prebuilt kernel. |
| Filtering | 64th-order Hamming-window FIR and 6th-order Butterworth IIR at a 500 Hz cutoff | The FIR has a constant nominal passband delay of 32 samples. The IIR’s delay varies with frequency and its poles stay inside the unit circle. |
| Convolution | MATLAB direct linear convolution and a zero-padded FFT product | The FFT method gives the same linear result within floating-point tolerance. An unpadded circular example makes the distinction visible. |

## Selected figures

![Input spectrum with three desired tones and an 800 Hz interference tone](docs/figures/input-spectrum.webp)

![Log-scale runtime of prebuilt DFT, end-to-end DFT and FFT](docs/figures/transform-runtime.webp)

![Magnitude response of the Hamming FIR and Butterworth IIR](docs/figures/filter-frequency-response.webp)

![Direct convolution and zero-padded FFT convolution timing comparison](docs/figures/convolution-runtime.webp)

| Browse the full figure set | Evidence |
| --- | --- |
| Input and transforms | [Input spectrum](docs/figures/input-spectrum.webp) · [Operation counts](docs/figures/transform-operation-counts.webp) · [Measured runtime](docs/figures/transform-runtime.webp) |
| Low-pass filters | [Magnitude response](docs/figures/filter-frequency-response.webp) · [Group delay](docs/figures/filter-group-delay.webp) · [Pole–zero diagram](docs/figures/filter-pole-zero.webp) · [Filtered waveforms](docs/figures/filtered-waveforms.webp) |
| Convolution | [Runtime](docs/figures/convolution-runtime.webp) · [Linear and circular output](docs/figures/linear-vs-circular.webp) |

## Reproduce

Use MATLAB with Signal Processing Toolbox. Run from the repository root or from a writable copy.

```sh
matlab -batch "Project36_Preflight_Validation_FINAL; Project36_Comparative_DSP_Benchmark_FINAL"
```

The preflight checks the MATLAB functions and numerical conventions. The benchmark writes into `Project36_Results_FINAL`. See [reproduction and interpretation](docs/reproduction.md) for the output layout, validation limits and timing caveats.

## Archived evidence

The rendered plots and transcribed numerical tables come from the archived submission. The archived MATLAB environment was MATLAB Online R2026a Update 5. Timing depends on machine, environment and methodology. The sampled convolution speedups were 1.56× to 4.71× for the archived workload. A crossover length remains unestablished.

- [Transform measurements](evidence/archived/Refined_DFT_FFT_Results_TRANSCRIBED.csv)
- [Filter measurements](evidence/archived/FIR_IIR_Results_TRANSCRIBED.csv) and [desired-tone gains](evidence/archived/Desired_Tone_Gains_TRANSCRIBED.csv)
- [Convolution measurements](evidence/archived/Refined_Convolution_Results_TRANSCRIBED.csv)
- [Image provenance](docs/provenance.json) and [artifact checksums](MANIFEST.sha256)
- [Portfolio case study](https://deven-gaikwad.vercel.app/work/matlab-dsp)

Deven Gaikwad · B.Tech Electronics and Communication Engineering (AI & ML)
