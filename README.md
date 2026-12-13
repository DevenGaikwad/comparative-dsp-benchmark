# Comparative DSP Benchmark

**MATLAB Project 36 · DES Pune University**  
A controlled comparison of transform cost, low-pass filter behavior and linear convolution.

![Experiment map showing the three study branches and the evidence available for each](docs/figures/experiment-map.svg)

## Experimental design

[Academic project report (PDF)](docs/reports/comparative-dsp-benchmark-report.pdf). Public technical edition with the archived MATLAB method, figures, measurements and scope.

The benchmark uses a two-second signal at 2 kHz with desired tones at 100, 250 and 400 Hz, an 800 Hz interferer and seeded Gaussian noise. Each comparison changes a defined part of the workload while retaining its published input and settings. [Original project architecture](docs/figures/architecture.webp) · [Configuration and method](docs/reproduction.md)

| Comparison | Method | Main evidence |
| --- | --- | --- |
| Transforms | Direct DFT and radix-2 FFT at 64–1,024 points | Setup-inclusive and kernel-only DFT timings, FFT timing, arithmetic counts and RMSE |
| Low-pass filters | 64th-order Hamming-window FIR and sixth-order Butterworth IIR at a 500 Hz cutoff | Magnitude response, group delay, pole locations and waveform comparisons |
| Linear convolution | Direct calculation versus a zero-padded spectral product | Runtime, sampled speedup and output agreement |

## Direct DFT and FFT

[![Archived timings for FFT, the previously constructed direct DFT kernel and the end-to-end DFT](docs/figures/transform-runtime.webp)](docs/figures/transform-runtime.webp)

The end-to-end curve includes DFT matrix construction. The kernel-only curve measures applying an existing matrix. The operation-count figure gives a theoretical comparison alongside the observed runtime. [Input spectrum](docs/figures/input-spectrum.webp) · [Operation counts](docs/figures/transform-operation-counts.webp) · [Transform table](evidence/archived/Refined_DFT_FFT_Results_TRANSCRIBED.csv)

## FIR and IIR response

[![Archived magnitude responses for the Hamming-window FIR and Butterworth IIR at a 500 Hz cutoff](docs/figures/filter-frequency-response.webp)](docs/figures/filter-frequency-response.webp)

[![Archived group delay curves with a constant nominal 32-sample FIR delay and frequency-dependent IIR delay](docs/figures/filter-group-delay.webp)](docs/figures/filter-group-delay.webp)

The 65-tap symmetric FIR has a nominal group delay of 32 samples. The IIR delay varies with frequency and its recorded poles are inside the unit circle. [Pole–zero diagram](docs/figures/filter-pole-zero.webp) · [Filtered waveforms](docs/figures/filtered-waveforms.webp) · [Filter metrics](evidence/archived/FIR_IIR_Results_TRANSCRIBED.csv) · [Tone gains](evidence/archived/Desired_Tone_Gains_TRANSCRIBED.csv)

## Linear convolution

[![Speedup derived from five archived MATLAB workload points, increasing from about 1.56 times at 128 samples to 4.71 times at 2,048](docs/figures/convolution-speedup.svg)](docs/figures/convolution-speedup.svg)

The speedup figure redraws the measured ratios from the archived CSV. The FFT length is chosen to contain the full linear output before cropping. An unpadded circular example shows why that distinction matters. Observed speedup ranged from **1.56× to 4.71×** across the five recorded input lengths. A crossover length remains unestablished. [Original runtime plot](docs/figures/convolution-runtime.webp) · [Linear and circular output](docs/figures/linear-vs-circular.webp) · [Convolution table](evidence/archived/Refined_Convolution_Results_TRANSCRIBED.csv)

## Reproduce in MATLAB

Use MATLAB with Signal Processing Toolbox from a writable copy of the repository.

~~~sh
matlab -batch "Project36_Preflight_Validation_FINAL; Project36_Comparative_DSP_Benchmark_FINAL"
~~~

The preflight verifies numerical conventions and dependencies. The benchmark writes the generated figures, tables and validation summary into **Project36_Results_FINAL**. The archived measurements were produced in MATLAB Online R2026a Update 5. Timing depends on the workload and environment. [Outputs, archived numerical checks and reproduction notes](docs/reproduction.md)

- [Archive figure provenance](docs/provenance.json) · [README figure sources](docs/readme-figures.md)
- [Artifact checksums](MANIFEST.sha256) · [Portfolio case study](https://deven-gaikwad.vercel.app/work/matlab-dsp)

Deven Gaikwad · B.Tech Electronics and Communication Engineering (AI & ML)
