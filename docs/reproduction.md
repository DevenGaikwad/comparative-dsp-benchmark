# Reproduction and interpretation

## Run the original MATLAB entry points

1. Open the repository in a MATLAB release with Signal Processing Toolbox and a writable working directory.
2. Run `Project36_Preflight_Validation_FINAL` and review the output.
3. Run `Project36_Comparative_DSP_Benchmark_FINAL`. The functions can also be called in one `matlab -batch` invocation from a command shell.
4. Inspect `Project36_Results_FINAL/Validation_Summary.txt` and the machine-specific timing tables. Keep new results separate from the archived submission.

| Generated path | Purpose |
| --- | --- |
| `Figures/` | Regenerated waveform, frequency-domain and timing figures |
| `Tables/` | Numerical comparisons and validation summaries |
| `Workspace/` | MATLAB data needed to revisit the run |
| `Benchmark_Manifest.txt` | Parameters and environment used by the benchmark |
| `Validation_Summary.txt` | Numerical check outcomes |

The program generates a deterministic input with `rng(42)`. Desired sinusoidal components use amplitudes 1.00, 0.60 and 0.35. The 800 Hz interferer uses amplitude 0.45 and the Gaussian noise standard deviation is 0.35.

## Read the results

- The transform comparison uses 64, 128, 256, 512 and 1,024 points. The direct matrix kernel and the full matrix-construction time answer different questions. The repeated timing loop adapts its batch count to the measurement window. Arithmetic counts are theoretical and listed separately from measured execution time.
- The low-pass comparison uses a 65-tap Hamming-window FIR and a 6th-order Butterworth IIR. The archived filter tables compare desired-tone preservation, attenuation of the interference tone, delay and output quality. The linear-phase FIR delay is `(65 - 1) / 2 = 32` samples.
- FFT linear convolution pads both input vectors to at least `M + L - 1` before the spectral product. The implementation uses the next power of two and crops to the legal linear length. The circular comparison deliberately uses an unpadded demonstration.
- The transcribed CSVs retain the precision available in the archived report. Small arithmetic differences from further rounding are expected.

## Archived numerical gates

| Measure | Acceptance threshold | Archived summary |
| --- | ---: | ---: |
| Maximum DFT-to-FFT RMSE | ≤ 1e-8 | 2.9899e-10 |
| Maximum linear-convolution RMSE | ≤ 1e-10 | 2.7519e-16 |
| FIR coefficient symmetry error | ≤ 1e-12 | 0 |
| Maximum IIR pole radius | < 1 | 0.767327 |

Publication verification checks the files, figures and their local references. A separate independent numerical sanity check recreates the central invariants. The figures and timings remain the archived MATLAB results. GNU Octave compatibility and a fresh MATLAB Online timing run remain unverified.
