function Project36_Comparative_DSP_Benchmark_FINAL
%% PROJECT 36 - COMPARATIVE DSP BENCHMARK: DFT, FFT, FIR AND IIR
% Student : Deven Gaikwad
% Class   : TY ECE
% Nature  : Solo, simulation-based DSP mini-project
%
% PURPOSE
%   A reproducible, multi-domain DSP benchmark that compares:
%   1) Direct DFT vs FFT: numerical equivalence, runtime, frequency-bin
%      spacing and conventional complex-operation counts.
%   2) 64th-order Hamming-window FIR vs 6th-order Butterworth IIR:
%      magnitude, phase, group delay, stability/symmetry, arithmetic cost,
%      signal fidelity, SNR and RMSE.
%   3) Direct linear convolution vs FFT-based fast convolution:
%      runtime, numerical equivalence and operation-count models.
%   4) Linear vs circular convolution: a short pedagogical demonstration
%      of time-domain aliasing when zero-padding is not sufficient.
%
% REQUIREMENTS
%   MATLAB + Signal Processing Toolbox. No hardware is required.
%
% SCIENTIFIC BENCHMARKING NOTE
%   Measured runtime depends on MATLAB release, CPU, OS, optimized numeric
%   libraries and current system load. Theoretical operation counts and
%   measured execution times are therefore reported separately.
%
% OUTPUT
%   A folder named Project36_Results_FINAL containing:
%   - 300-dpi PNG plots (+ editable FIG files where supported)
%   - CSV tables
%   - benchmark manifest and validation summary
%   - MAT workspace with all measured results

clc;
close all;

cfg = project_config();
rng(cfg.randomSeed,'twister');

validate_environment(cfg);
prepare_output_folders(cfg);
print_project_header(cfg);

%% 1. Reproducible benchmark signal
signals = generate_signals(cfg);
plot_input_signals(signals,cfg);

%% 2. Direct DFT vs FFT
transformResults = benchmark_transforms(signals.xNoisy,cfg);

%% 3. FIR vs IIR filtering
filters = design_filters(cfg);
filterResults = benchmark_filters(signals,filters,cfg);

%% 4. Direct vs FFT-based linear convolution
convResults = benchmark_convolution(signals.xNoisy,filters.bFIR,cfg);

%% 5. Linear vs circular convolution demonstration
convTypeResults = demonstrate_convolution_types(cfg);

%% 6. Internal validation and export
validationResults = validate_results(transformResults,filterResults,convResults,filters,cfg);
export_results(transformResults,filterResults,convResults,convTypeResults, ...
    validationResults,signals,filters,cfg);

fprintf('\n===============================================================\n');
fprintf(' PROJECT EXECUTION COMPLETED\n');
fprintf('===============================================================\n');
fprintf('Results folder : %s\n',cfg.outputDir);
fprintf('Validation     : %s\n',validationResults.overallStatus);
fprintf('Open the CSV files and figures for measured report values.\n');
fprintf('Do not replace measured values with assumed or fabricated values.\n\n');
end

%% ========================================================================
%  CONFIGURATION AND ENVIRONMENT
% ========================================================================

function cfg = project_config()
%PROJECT_CONFIG Centralized configuration for reproducibility.

cfg.projectTitle = 'Comparative DSP Benchmark: DFT, FFT, FIR and IIR';
cfg.projectID = 36;
cfg.student = 'Deven Gaikwad';
cfg.className = 'TY ECE';

% Sampling and signal model
cfg.Fs = 2000;                      % Sampling frequency (Hz)
cfg.duration = 2.0;                 % Duration (s)
cfg.usefulFreq = [100 250 400];
cfg.usefulAmp  = [1.00 0.60 0.35];
cfg.interferenceFreq = 800;         % Out-of-band interference (Hz)
cfg.interferenceAmp = 0.45;
cfg.noiseStd = 0.35;                % Gaussian-noise standard deviation
cfg.randomSeed = 42;

% DFT/FFT benchmark
cfg.transformLengths = [64 128 256 512 1024];
cfg.runtimeRepeats = 7;             % repeated batched-median timing blocks

% FIR/IIR benchmark
cfg.cutoffHz = 500;
cfg.firOrder = 64;
cfg.iirOrder = 6;
cfg.responsePoints = 4096;
cfg.phaseEvalMaxHz = 400;           % avoid transition band in phase fit
cfg.referenceDelayHz = 250;         % IIR delay-alignment reference
cfg.transientIgnore_s = 0.10;

% Convolution benchmark
cfg.convInputLengths = [128 256 512 1024 2048];

% Validation tolerances
cfg.transformRMSETol = 1e-8;
cfg.convRMSETol = 1e-10;
cfg.firSymmetryTol = 1e-12;

% Output
cfg.outputDir = 'Project36_Results_FINAL';
cfg.figDir = fullfile(cfg.outputDir,'Figures');
cfg.tableDir = fullfile(cfg.outputDir,'Tables');
cfg.workspaceDir = fullfile(cfg.outputDir,'Workspace');
cfg.showFigures = 'on';             % change to 'off' for batch execution
end

function validate_environment(cfg)
%VALIDATE_ENVIRONMENT Check required MATLAB functions before computation.

required = {'fft','ifft','filter','fir1','butter','freqz','grpdelay'};
missing = {};
for i = 1:numel(required)
    if exist(required{i},'file') == 0 && exist(required{i},'builtin') == 0
        missing{end+1} = required{i}; %#ok<AGROW>
    end
end

if ~isempty(missing)
    error('Missing required MATLAB functions: %s. Check Signal Processing Toolbox.', ...
        strjoin(missing,', '));
end

if cfg.Fs <= 2*max([cfg.usefulFreq cfg.interferenceFreq])
    error('Sampling frequency violates the strict Nyquist requirement for the configured tones.');
end

if cfg.cutoffHz >= cfg.Fs/2
    error('Low-pass cutoff must be below the Nyquist frequency.');
end

if any(mod(log2(cfg.transformLengths),1) ~= 0)
    error('Transform lengths must be powers of two for the radix-2 benchmark.');
end
end

function prepare_output_folders(cfg)
folders = {cfg.outputDir,cfg.figDir,cfg.tableDir,cfg.workspaceDir};
for i = 1:numel(folders)
    if ~exist(folders{i},'dir')
        mkdir(folders{i});
    end
end
end

function print_project_header(cfg)
fprintf('\n===============================================================\n');
fprintf(' PROJECT %d: %s\n',cfg.projectID,cfg.projectTitle);
fprintf('===============================================================\n');
fprintf('Student         : %s\n',cfg.student);
fprintf('Class           : %s\n',cfg.className);
fprintf('MATLAB version  : %s\n',version);
try
    fprintf('MATLAB release  : %s\n',version('-release'));
catch
end
fprintf('Computer        : %s\n',computer);
fprintf('Sampling rate   : %.0f Hz\n',cfg.Fs);
fprintf('Duration        : %.2f s\n',cfg.duration);
fprintf('Random seed     : %d\n',cfg.randomSeed);
fprintf('Results folder  : %s\n\n',cfg.outputDir);
end

%% ========================================================================
%  SIGNAL GENERATION AND INPUT ANALYSIS
% ========================================================================

function signals = generate_signals(cfg)
%GENERATE_SIGNALS Generate deterministic clean signal + controlled noise.

t = 0:1/cfg.Fs:cfg.duration-1/cfg.Fs;
xClean = zeros(size(t));

for m = 1:numel(cfg.usefulFreq)
    xClean = xClean + cfg.usefulAmp(m)*sin(2*pi*cfg.usefulFreq(m)*t);
end

broadbandNoise = cfg.noiseStd*randn(size(t));
interference = cfg.interferenceAmp*sin(2*pi*cfg.interferenceFreq*t);
xNoisy = xClean + broadbandNoise + interference;

signals.t = t;
signals.xClean = xClean;
signals.xNoisy = xNoisy;
signals.broadbandNoise = broadbandNoise;
signals.interference = interference;
end

function plot_input_signals(signals,cfg)
%PLOT_INPUT_SIGNALS Time-domain waveform and one-sided magnitude spectrum.

N = numel(signals.xNoisy);
Nfft = 2^nextpow2(N);
f = (0:Nfft/2)*(cfg.Fs/Nfft);

XC = fft(signals.xClean,Nfft);
XN = fft(signals.xNoisy,Nfft);
magC = one_sided_magnitude(XC,N);
magN = one_sided_magnitude(XN,N);

fig = figure('Name','Input Signal Analysis','Color','w','Visible',cfg.showFigures);
subplot(2,1,1);
plot(signals.t,signals.xClean,'LineWidth',1.0); hold on;
plot(signals.t,signals.xNoisy,'LineWidth',0.8);
xlim([0 0.08]); grid on;
xlabel('Time (s)'); ylabel('Amplitude');
title('Clean and Noisy Benchmark Signals');
legend('Clean','Noisy','Location','best');

subplot(2,1,2);
plot(f,magC,'LineWidth',1.0); hold on;
plot(f,magN,'LineWidth',0.8);
xlim([0 cfg.Fs/2]); grid on;
xlabel('Frequency (Hz)'); ylabel('Magnitude');
title(sprintf('Single-Sided Spectrum (FFT grid spacing %.4f Hz)',cfg.Fs/Nfft));
legend('Clean','Noisy','Location','best');

save_figure(fig,fullfile(cfg.figDir,'01_Input_Signal_Analysis'),cfg);
end

function mag = one_sided_magnitude(X,Noriginal)
%ONE_SIDED_MAGNITUDE Return a conventional one-sided magnitude sequence.
L = numel(X);
mag = abs(X(1:L/2+1))/Noriginal;
if numel(mag) > 2
    mag(2:end-1) = 2*mag(2:end-1);
end
end

%% ========================================================================
%  DFT vs FFT BENCHMARK
% ========================================================================

function results = benchmark_transforms(x,cfg)
%BENCHMARK_TRANSFORMS Benchmark transform accuracy and computation.

Nvec = cfg.transformLengths(:);
nCases = numel(Nvec);

matrixBuildTime = zeros(nCases,1);
directKernelTime = zeros(nCases,1);
directEndToEndTime = zeros(nCases,1);
fftTime = zeros(nCases,1);
rmse = zeros(nCases,1);
maxAbsError = zeros(nCases,1);
freqResolution = zeros(nCases,1);
directMult = zeros(nCases,1);
directAdd = zeros(nCases,1);
fftMult = zeros(nCases,1);
fftAdd = zeros(nCases,1);

fprintf('--- DFT vs FFT benchmark ---\n');

for i = 1:nCases
    N = Nvec(i);
    xN = x(1:N).';

    % Precompute matrix so kernel timing is distinct from setup timing.
    D = build_dft_matrix(N);

    matrixBuildTime(i) = robust_runtime(@() build_dft_matrix(N),cfg.runtimeRepeats);
    directKernelTime(i) = robust_runtime(@() D*xN,cfg.runtimeRepeats);
    directEndToEndTime(i) = robust_runtime(@() direct_dft_matrix(xN),cfg.runtimeRepeats);
    fftTime(i) = robust_runtime(@() fft(xN),cfg.runtimeRepeats);

    Xd = D*xN;
    Xf = fft(xN);

    difference = Xd-Xf;
    rmse(i) = sqrt(mean(abs(difference).^2));
    maxAbsError(i) = max(abs(difference));
    freqResolution(i) = cfg.Fs/N;

    % Conventional textbook operation counts.
    directMult(i) = N^2;
    directAdd(i) = N*(N-1);
    fftMult(i) = (N/2)*log2(N);
    fftAdd(i) = N*log2(N);

    fprintf(['N=%4d | DFT-kernel %.6g s | DFT-end-to-end %.6g s | ' ...
        'FFT %.6g s | RMSE %.3e\n'],N,directKernelTime(i), ...
        directEndToEndTime(i),fftTime(i),rmse(i));
end

measuredKernelSpeedup = directKernelTime ./ max(fftTime,eps);
measuredEndToEndSpeedup = directEndToEndTime ./ max(fftTime,eps);
theoreticalMultReduction = directMult ./ fftMult;

T = table(Nvec,freqResolution,matrixBuildTime,directKernelTime, ...
    directEndToEndTime,fftTime,measuredKernelSpeedup,measuredEndToEndSpeedup, ...
    rmse,maxAbsError,directMult,directAdd,fftMult,fftAdd,theoreticalMultReduction, ...
    'VariableNames',{'N','BinSpacing_Hz','DFTMatrixBuild_Time_s', ...
    'DirectDFT_Kernel_Time_s','DirectDFT_EndToEnd_Time_s','FFT_Time_s', ...
    'KernelMeasuredSpeedup','EndToEndMeasuredSpeedup','DFT_FFT_RMSE', ...
    'DFT_FFT_MaxAbsError','DirectDFT_ComplexMult','DirectDFT_ComplexAdd', ...
    'Radix2FFT_ComplexMult','Radix2FFT_ComplexAdd','TheoreticalMultReduction'});

results.table = T;
results.maxRMSE = max(rmse);

fig = figure('Name','DFT vs FFT Runtime','Color','w','Visible',cfg.showFigures);
semilogy(Nvec,directKernelTime,'-o','LineWidth',1.4); hold on;
semilogy(Nvec,directEndToEndTime,'-d','LineWidth',1.4);
semilogy(Nvec,fftTime,'-s','LineWidth',1.4);
grid on;
xlabel('Transform length N'); ylabel('Execution time (s), log scale');
title('Measured Runtime: Direct DFT vs FFT');
legend('Direct DFT kernel','Direct DFT end-to-end','FFT','Location','northwest');
save_figure(fig,fullfile(cfg.figDir,'02_DFT_vs_FFT_Runtime'),cfg);

fig = figure('Name','DFT vs FFT Operation Counts','Color','w','Visible',cfg.showFigures);
loglog(Nvec,directMult,'-o','LineWidth',1.4); hold on;
loglog(Nvec,fftMult,'-s','LineWidth',1.4);
grid on;
xlabel('Transform length N'); ylabel('Complex multiplications');
title('Theoretical Complex-Multiplication Count');
legend('Direct DFT: N^2','Radix-2 FFT: (N/2)log_2N','Location','northwest');
save_figure(fig,fullfile(cfg.figDir,'03_DFT_vs_FFT_Operations'),cfg);
end

function D = build_dft_matrix(N)
%BUILD_DFT_MATRIX N-by-N twiddle-factor matrix.
n = 0:N-1;
W = exp(-1j*2*pi/N);
D = W.^(n.'*n);
end

function X = direct_dft_matrix(x)
%DIRECT_DFT_MATRIX Direct N-point DFT using matrix multiplication.
x = x(:);
D = build_dft_matrix(numel(x));
X = D*x;
end

%% ========================================================================
%  FIR vs IIR BENCHMARK
% ========================================================================

function filters = design_filters(cfg)
%DESIGN_FILTERS Design syllabus-aligned low-pass filters.

Wn = cfg.cutoffHz/(cfg.Fs/2);

bFIR = fir1(cfg.firOrder,Wn,'low',hamming(cfg.firOrder+1));
aFIR = 1;
[bIIR,aIIR] = butter(cfg.iirOrder,Wn,'low');

filters.bFIR = bFIR;
filters.aFIR = aFIR;
filters.bIIR = bIIR;
filters.aIIR = aIIR;
filters.firSymmetryError = max(abs(bFIR-fliplr(bFIR)));
filters.iirPoles = roots(aIIR);
filters.iirPoleRadii = abs(filters.iirPoles);
filters.iirStable = all(filters.iirPoleRadii < 1);
end

function results = benchmark_filters(signals,filters,cfg)
%BENCHMARK_FILTERS Compare response, phase, delay and signal quality.

[HFIR,f] = freqz(filters.bFIR,filters.aFIR,cfg.responsePoints,cfg.Fs);
[HIIR,~] = freqz(filters.bIIR,filters.aIIR,cfg.responsePoints,cfg.Fs);

magFIRdB = 20*log10(abs(HFIR)+eps);
magIIRdB = 20*log10(abs(HIIR)+eps);
phaseFIR = unwrap(angle(HFIR));
phaseIIR = unwrap(angle(HIIR));

[gdFIR,fgd] = grpdelay(filters.bFIR,filters.aFIR,cfg.responsePoints,cfg.Fs);
[gdIIR,~] = grpdelay(filters.bIIR,filters.aIIR,cfg.responsePoints,cfg.Fs);

passMask = f <= cfg.phaseEvalMaxHz;
pFIR = polyfit(f(passMask),phaseFIR(passMask),1);
pIIR = polyfit(f(passMask),phaseIIR(passMask),1);
phaseFitFIR = polyval(pFIR,f(passMask));
phaseFitIIR = polyval(pIIR,f(passMask));
phaseLinearityRMSE_FIR = sqrt(mean((phaseFIR(passMask)-phaseFitFIR).^2));
phaseLinearityRMSE_IIR = sqrt(mean((phaseIIR(passMask)-phaseFitIIR).^2));

gdPassMask = fgd <= cfg.phaseEvalMaxHz;
groupDelayMeanFIR = mean(gdFIR(gdPassMask));
groupDelayMeanIIR = mean(gdIIR(gdPassMask));
groupDelayVariationFIR = max(gdFIR(gdPassMask))-min(gdFIR(gdPassMask));
groupDelayVariationIIR = max(gdIIR(gdPassMask))-min(gdIIR(gdPassMask));

attenuation800_FIR = -interp1(f,magFIRdB,cfg.interferenceFreq,'linear');
attenuation800_IIR = -interp1(f,magIIRdB,cfg.interferenceFreq,'linear');

% Passband magnitude at the three desired tones.
passGainFIR = zeros(numel(cfg.usefulFreq),1);
passGainIIR = zeros(numel(cfg.usefulFreq),1);
for m = 1:numel(cfg.usefulFreq)
    passGainFIR(m) = interp1(f,magFIRdB,cfg.usefulFreq(m),'linear');
    passGainIIR(m) = interp1(f,magIIRdB,cfg.usefulFreq(m),'linear');
end
passbandGainErrorFIR = max(abs(passGainFIR));
passbandGainErrorIIR = max(abs(passGainIIR));

% Causal filtering preserves the true phase behavior.
yFIR = filter(filters.bFIR,filters.aFIR,signals.xNoisy);
yIIR = filter(filters.bIIR,filters.aIIR,signals.xNoisy);

firDelay = cfg.firOrder/2;
iirDelay = round(interp1(fgd,gdIIR,cfg.referenceDelayHz,'linear','extrap'));

[refFIR,testFIR] = delay_compensated_overlap(signals.xClean,yFIR,firDelay,cfg);
[refIIR,testIIR] = delay_compensated_overlap(signals.xClean,yIIR,iirDelay,cfg);

snrInput = reference_snr(signals.xClean,signals.xNoisy);
snrFIR = reference_snr(refFIR,testFIR);
snrIIR = reference_snr(refIIR,testIIR);
rmseFIR = sqrt(mean((refFIR-testFIR).^2));
rmseIIR = sqrt(mean((refIIR-testIIR).^2));
corrFIR = normalized_correlation(refFIR,testFIR);
corrIIR = normalized_correlation(refIIR,testIIR);

% Actual 800-Hz component measured in input/output signals.
input800Amp = tone_amplitude(signals.xNoisy,cfg.Fs,cfg.interferenceFreq);
fir800Amp = tone_amplitude(yFIR,cfg.Fs,cfg.interferenceFreq);
iir800Amp = tone_amplitude(yIIR,cfg.Fs,cfg.interferenceFreq);
actualRejectionFIR = 20*log10(max(input800Amp,eps)/max(fir800Amp,eps));
actualRejectionIIR = 20*log10(max(input800Amp,eps)/max(iir800Amp,eps));

% Direct-form theoretical arithmetic counts per output sample.
firRealMultPerSample = cfg.firOrder+1;
firRealAddPerSample = cfg.firOrder;
iirRealMultPerSample = (cfg.iirOrder+1)+cfg.iirOrder;
iirRealAddPerSample = cfg.iirOrder+(cfg.iirOrder-1)+1;

method = {'FIR (Hamming)';'IIR (Butterworth)'};
order = [cfg.firOrder;cfg.iirOrder];
stable = [true;filters.iirStable];
delaySamples = [firDelay;iirDelay];
phaseRMSE = [phaseLinearityRMSE_FIR;phaseLinearityRMSE_IIR];
groupDelayMean = [groupDelayMeanFIR;groupDelayMeanIIR];
groupDelayVariation = [groupDelayVariationFIR;groupDelayVariationIIR];
attenuation800 = [attenuation800_FIR;attenuation800_IIR];
passbandGainError = [passbandGainErrorFIR;passbandGainErrorIIR];
outputSNR = [snrFIR;snrIIR];
snrImprovement = [snrFIR-snrInput;snrIIR-snrInput];
waveformRMSE = [rmseFIR;rmseIIR];
correlation = [corrFIR;corrIIR];
actual800Rejection = [actualRejectionFIR;actualRejectionIIR];
realMultPerSample = [firRealMultPerSample;iirRealMultPerSample];
realAddPerSample = [firRealAddPerSample;iirRealAddPerSample];

T = table(method,order,stable,delaySamples,phaseRMSE,groupDelayMean, ...
    groupDelayVariation,attenuation800,passbandGainError,outputSNR, ...
    snrImprovement,waveformRMSE,correlation,actual800Rejection, ...
    realMultPerSample,realAddPerSample, ...
    'VariableNames',{'Method','Order','Stable','DelayUsed_samples', ...
    'PassbandPhaseLinearity_RMSE_rad','MeanGroupDelay_samples', ...
    'GroupDelayVariation_samples','TheoreticalAttenuationAt800Hz_dB', ...
    'MaxDesiredToneGainError_dB','AlignedOutputSNR_dB','SNRImprovement_dB', ...
    'AlignedWaveformRMSE','AlignedCorrelation','Measured800HzRejection_dB', ...
    'RealMult_PerOutputSample','RealAdd_PerOutputSample'});

ToneT = table(cfg.usefulFreq(:),passGainFIR,passGainIIR, ...
    'VariableNames',{'DesiredTone_Hz','FIR_Gain_dB','IIR_Gain_dB'});

results.table = T;
results.toneTable = ToneT;
results.inputSNR_dB = snrInput;
results.firSymmetryError = filters.firSymmetryError;
results.iirMaxPoleRadius = max(filters.iirPoleRadii);
results.input800Amp = input800Amp;

fprintf('\n--- FIR vs IIR benchmark ---\n');
fprintf('Input SNR             : %.3f dB\n',snrInput);
fprintf('FIR symmetry error    : %.3e\n',filters.firSymmetryError);
fprintf('IIR max pole radius   : %.6f (stable=%d)\n', ...
    results.iirMaxPoleRadius,filters.iirStable);
disp(T);

fig = figure('Name','FIR vs IIR Frequency Response','Color','w','Visible',cfg.showFigures);
subplot(2,1,1);
plot(f,magFIRdB,'LineWidth',1.2); hold on;
plot(f,magIIRdB,'LineWidth',1.2);
plot_vertical_marker(cfg.cutoffHz,[-120 5],'--');
plot_vertical_marker(cfg.interferenceFreq,[-120 5],':');
xlim([0 cfg.Fs/2]); ylim([-120 5]); grid on;
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
title('Magnitude Response'); legend('FIR','IIR','Location','best');

subplot(2,1,2);
plot(f,phaseFIR,'LineWidth',1.2); hold on;
plot(f,phaseIIR,'LineWidth',1.2);
xlim([0 cfg.Fs/2]); grid on;
xlabel('Frequency (Hz)'); ylabel('Unwrapped phase (rad)');
title('Phase Response'); legend('FIR','IIR','Location','best');
save_figure(fig,fullfile(cfg.figDir,'04_FIR_vs_IIR_Frequency_Response'),cfg);

fig = figure('Name','FIR vs IIR Group Delay','Color','w','Visible',cfg.showFigures);
plot(fgd,gdFIR,'LineWidth',1.2); hold on;
plot(fgd,gdIIR,'LineWidth',1.2);
xlim([0 cfg.Fs/2]); grid on;
xlabel('Frequency (Hz)'); ylabel('Group delay (samples)');
title('FIR vs IIR Group Delay'); legend('FIR','IIR','Location','best');
save_figure(fig,fullfile(cfg.figDir,'05_FIR_vs_IIR_Group_Delay'),cfg);

fig = figure('Name','Filtered Waveforms','Color','w','Visible',cfg.showFigures);
subplot(3,1,1); plot(signals.t,signals.xNoisy); xlim([0 0.08]); grid on;
title('Noisy Input'); ylabel('Amplitude');
subplot(3,1,2); plot(signals.t,yFIR); xlim([0 0.08]); grid on;
title('Causal FIR Output'); ylabel('Amplitude');
subplot(3,1,3); plot(signals.t,yIIR); xlim([0 0.08]); grid on;
title('Causal IIR Output'); xlabel('Time (s)'); ylabel('Amplitude');
save_figure(fig,fullfile(cfg.figDir,'06_Filtered_Waveforms'),cfg);

% Pole-zero visualization enhances stability/structure interpretation.
fig = figure('Name','Filter Pole-Zero Maps','Color','w','Visible',cfg.showFigures);
subplot(1,2,1); zplane(filters.bFIR,filters.aFIR); title('FIR Pole-Zero Map');
subplot(1,2,2); zplane(filters.bIIR,filters.aIIR); title('IIR Pole-Zero Map');
save_figure(fig,fullfile(cfg.figDir,'07_Filter_Pole_Zero_Maps'),cfg);
end

function plot_vertical_marker(xValue,yLimits,lineStyle)
%PLOT_VERTICAL_MARKER Compatibility-friendly replacement for xline().
plot([xValue xValue],yLimits,lineStyle,'LineWidth',1.0);
end

function [ref,test] = delay_compensated_overlap(reference,y,delaySamples,cfg)
%DELAY_COMPENSATED_OVERLAP Remove one estimated integer delay + transient.

delaySamples = max(0,round(delaySamples));
transientSamples = round(cfg.transientIgnore_s*cfg.Fs);
startY = 1+delaySamples+transientSamples;
endY = min(numel(y),numel(reference)+delaySamples-transientSamples);

if endY <= startY
    error('Insufficient overlap after delay/transient compensation.');
end

yIndex = startY:endY;
refIndex = (startY-delaySamples):(endY-delaySamples);

ref = reference(refIndex).';
test = y(yIndex).';
ref = ref(:);
test = test(:);
end

function s = reference_snr(reference,testSignal)
reference = reference(:);
testSignal = testSignal(:);
e = testSignal-reference;
s = 10*log10(sum(reference.^2)/max(sum(e.^2),eps));
end

function c = normalized_correlation(x,y)
x = x(:)-mean(x(:));
y = y(:)-mean(y(:));
c = real((x'*y)/sqrt(max((x'*x)*(y'*y),eps)));
end

function A = tone_amplitude(x,Fs,f0)
x = x(:);
N = numel(x);
n = (0:N-1).';
C = sum(x.*exp(-1j*2*pi*f0*n/Fs));
A = 2*abs(C)/N;
end

%% ========================================================================
%  CONVOLUTION BENCHMARKS
% ========================================================================

function results = benchmark_convolution(x,h,cfg)
%BENCHMARK_CONVOLUTION Direct vs FFT-based linear convolution.

lengths = cfg.convInputLengths(:);
M = numel(h);
nCases = numel(lengths);

directTime = zeros(nCases,1);
fftTime = zeros(nCases,1);
rmse = zeros(nCases,1);
maxAbsError = zeros(nCases,1);
nfftVec = zeros(nCases,1);
directMult = zeros(nCases,1);
directAdd = zeros(nCases,1);
fftMult = zeros(nCases,1);
fftAdd = zeros(nCases,1);

fprintf('\n--- Direct vs FFT-based linear convolution ---\n');

for i = 1:nCases
    Lx = lengths(i);
    xN = x(1:Lx).';
    hN = h(:);
    Ly = Lx+M-1;
    Nfft = 2^nextpow2(Ly);

    directTime(i) = robust_runtime(@() direct_linear_convolution(xN,hN),cfg.runtimeRepeats);
    fftTime(i) = robust_runtime(@() fft_linear_convolution(xN,hN),cfg.runtimeRepeats);

    yd = direct_linear_convolution(xN,hN);
    yf = fft_linear_convolution(xN,hN);
    difference = yd-yf;
    rmse(i) = sqrt(mean(abs(difference).^2));
    maxAbsError(i) = max(abs(difference));

    nfftVec(i) = Nfft;
    directMult(i) = Lx*M;
    directAdd(i) = Lx*M-Ly;

    % Two forward FFTs + one IFFT + Nfft spectral products.
    fftMult(i) = 3*(Nfft/2)*log2(Nfft)+Nfft;
    fftAdd(i) = 3*Nfft*log2(Nfft);

    fprintf('Lx=%4d, M=%3d, Nfft=%4d | Direct %.6g s | FFT %.6g s | RMSE %.3e\n', ...
        Lx,M,Nfft,directTime(i),fftTime(i),rmse(i));
end

speedup = directTime ./ max(fftTime,eps);
T = table(lengths,repmat(M,nCases,1),nfftVec,directTime,fftTime,speedup, ...
    rmse,maxAbsError,directMult,directAdd,fftMult,fftAdd, ...
    'VariableNames',{'InputLength','FIRLength','FFTLength','DirectConv_Time_s', ...
    'FFTConv_Time_s','MeasuredSpeedup','Output_RMSE','MaxAbsError', ...
    'DirectConv_RealMult','DirectConv_RealAdd','FFTConv_ComplexMult_Approx', ...
    'FFTConv_ComplexAdd_Approx'});

results.table = T;
results.maxRMSE = max(rmse);

fig = figure('Name','Convolution Runtime','Color','w','Visible',cfg.showFigures);
semilogy(lengths,directTime,'-o','LineWidth',1.4); hold on;
semilogy(lengths,fftTime,'-s','LineWidth',1.4);
grid on;
xlabel('Input sequence length'); ylabel('Execution time (s), log scale');
title('Direct vs FFT-Based Linear Convolution');
legend('Direct convolution','FFT-based convolution','Location','northwest');
save_figure(fig,fullfile(cfg.figDir,'08_Convolution_Runtime'),cfg);
end

function y = direct_linear_convolution(x,h)
%DIRECT_LINEAR_CONVOLUTION Explicit convolution summation.
x = x(:);
h = h(:);
Lx = numel(x);
Lh = numel(h);
Ly = Lx+Lh-1;
y = zeros(Ly,1);

for n = 1:Ly
    kMin = max(1,n-Lh+1);
    kMax = min(Lx,n);
    acc = 0;
    for k = kMin:kMax
        acc = acc+x(k)*h(n-k+1);
    end
    y(n) = acc;
end
end

function y = fft_linear_convolution(x,h)
%FFT_LINEAR_CONVOLUTION Linear convolution via zero-padding + FFT/IFFT.
x = x(:);
h = h(:);
Ly = numel(x)+numel(h)-1;
Nfft = 2^nextpow2(Ly);
yAll = ifft(fft(x,Nfft).*fft(h,Nfft));
y = real(yAll(1:Ly));
end

function results = demonstrate_convolution_types(cfg)
%DEMONSTRATE_CONVOLUTION_TYPES Show linear vs circular convolution aliasing.

x = [1 2 3 4].';
h = [1 -1 2].';
yLinear = direct_linear_convolution(x,h);
Ncirc = max(numel(x),numel(h));
yCircular = real(ifft(fft(x,Ncirc).*fft(h,Ncirc)));

% Fold the linear result modulo Ncirc; it must equal circular convolution.
yFolded = zeros(Ncirc,1);
for n = 1:numel(yLinear)
    idx = mod(n-1,Ncirc)+1;
    yFolded(idx) = yFolded(idx)+yLinear(n);
end
foldingError = max(abs(yFolded-yCircular));

results.x = x;
results.h = h;
results.linear = yLinear;
results.circular = yCircular;
results.foldedLinear = yFolded;
results.foldingMaxError = foldingError;

% Create equal-length CSV-friendly table.
idx = (0:numel(yLinear)-1).';
circularPadded = NaN(size(yLinear));
foldedPadded = NaN(size(yLinear));
circularPadded(1:Ncirc) = yCircular;
foldedPadded(1:Ncirc) = yFolded;
results.table = table(idx,yLinear,circularPadded,foldedPadded, ...
    'VariableNames',{'n','LinearConvolution','CircularConvolution_N4', ...
    'LinearFoldedModulo4'});

fig = figure('Name','Linear vs Circular Convolution','Color','w','Visible',cfg.showFigures);
subplot(2,1,1);
stem(0:numel(yLinear)-1,yLinear,'filled'); grid on;
xlabel('n'); ylabel('Amplitude'); title('Linear Convolution');
subplot(2,1,2);
stem(0:Ncirc-1,yCircular,'filled'); hold on;
stem(0:Ncirc-1,yFolded,'o'); grid on;
xlabel('n'); ylabel('Amplitude');
title('Circular Convolution = Folded/Aliased Linear Convolution');
legend('Circular convolution','Linear result folded modulo N','Location','best');
save_figure(fig,fullfile(cfg.figDir,'09_Linear_vs_Circular_Convolution'),cfg);
end

%% ========================================================================
%  RUNTIME, VALIDATION, EXPORT
% ========================================================================

function t = robust_runtime(fun,repeats)
%ROBUST_RUNTIME Adaptive batched median timing for fast DSP operations.
% Warm up once, double the batch until it lasts approximately 50 ms,
% then report the median per-call time across repeated calibrated blocks.

targetBlockTime = 0.05;
maxBatchCount = 1048576;

fun(); % untimed warm-up
batchCount = 1;

while true
    tic;
    for k = 1:batchCount
        fun();
    end
    elapsed = toc;
    if elapsed >= targetBlockTime || batchCount >= maxBatchCount
        break;
    end
    batchCount = min(2*batchCount,maxBatchCount);
end

times = zeros(repeats,1);
for r = 1:repeats
    tic;
    for k = 1:batchCount
        fun();
    end
    times(r) = toc / batchCount;
end
t = median(times);
end

function validation = validate_results(transformResults,filterResults,convResults,filters,cfg)
%VALIDATE_RESULTS Automated scientific sanity checks.

checks = {};
passes = [];
values = [];
limits = [];

checks{end+1} = 'Maximum DFT-vs-FFT RMSE';
values(end+1) = transformResults.maxRMSE;
limits(end+1) = cfg.transformRMSETol;
passes(end+1) = values(end) <= limits(end);

checks{end+1} = 'Maximum direct-vs-FFT convolution RMSE';
values(end+1) = convResults.maxRMSE;
limits(end+1) = cfg.convRMSETol;
passes(end+1) = values(end) <= limits(end);

checks{end+1} = 'FIR symmetry error';
values(end+1) = filters.firSymmetryError;
limits(end+1) = cfg.firSymmetryTol;
passes(end+1) = values(end) <= limits(end);

checks{end+1} = 'IIR maximum pole radius';
values(end+1) = filterResults.iirMaxPoleRadius;
limits(end+1) = 1.0;
passes(end+1) = filterResults.iirMaxPoleRadius < 1.0;

validation.table = table(checks(:),logical(passes(:)),values(:),limits(:), ...
    'VariableNames',{'Check','Pass','MeasuredValue','AcceptanceLimit'});
validation.allPass = all(passes);
if validation.allPass
    validation.overallStatus = 'PASS - all numerical validation checks satisfied';
else
    validation.overallStatus = 'ATTENTION - one or more validation checks failed';
end
end

function export_results(transformResults,filterResults,convResults,convTypeResults, ...
    validationResults,signals,filters,cfg)
%EXPORT_RESULTS Export all numeric evidence and reproducibility metadata.

writetable(transformResults.table,fullfile(cfg.tableDir,'DFT_vs_FFT_Benchmark.csv'));
writetable(filterResults.table,fullfile(cfg.tableDir,'FIR_vs_IIR_Benchmark.csv'));
writetable(filterResults.toneTable,fullfile(cfg.tableDir,'Desired_Tone_Gain_Analysis.csv'));
writetable(convResults.table,fullfile(cfg.tableDir,'Direct_vs_FFT_Convolution.csv'));
writetable(convTypeResults.table,fullfile(cfg.tableDir,'Linear_vs_Circular_Convolution.csv'));
writetable(validationResults.table,fullfile(cfg.tableDir,'Validation_Checks.csv'));

fid = fopen(fullfile(cfg.outputDir,'Benchmark_Manifest.txt'),'w');
fprintf(fid,'Project %d: %s\n',cfg.projectID,cfg.projectTitle);
fprintf(fid,'Student: %s\nClass: %s\n',cfg.student,cfg.className);
fprintf(fid,'MATLAB version: %s\n',version);
try
    fprintf(fid,'MATLAB release: %s\n',version('-release'));
catch
end
fprintf(fid,'Computer: %s\n',computer);
fprintf(fid,'Sampling frequency: %.0f Hz\n',cfg.Fs);
fprintf(fid,'Duration: %.3f s\n',cfg.duration);
fprintf(fid,'Useful components: %s Hz\n',mat2str(cfg.usefulFreq));
fprintf(fid,'Interference frequency: %.0f Hz\n',cfg.interferenceFreq);
fprintf(fid,'Nominal LPF cutoff: %.0f Hz\n',cfg.cutoffHz);
fprintf(fid,'FIR order: %d (Hamming window)\n',cfg.firOrder);
fprintf(fid,'IIR order: %d (Butterworth)\n',cfg.iirOrder);
fprintf(fid,'Random seed: %d\n',cfg.randomSeed);
fprintf(fid,'Input SNR: %.6f dB\n',filterResults.inputSNR_dB);
fprintf(fid,'FIR symmetry error: %.6e\n',filterResults.firSymmetryError);
fprintf(fid,'IIR maximum pole radius: %.6f\n',filterResults.iirMaxPoleRadius);
fprintf(fid,'Validation status: %s\n',validationResults.overallStatus);
fclose(fid);

fid = fopen(fullfile(cfg.outputDir,'Validation_Summary.txt'),'w');
fprintf(fid,'PROJECT 36 - AUTOMATED VALIDATION SUMMARY\n\n');
fprintf(fid,'%s\n\n',validationResults.overallStatus);
for i = 1:height(validationResults.table)
    fprintf(fid,'%s | pass=%d | measured=%.6e | limit=%.6e\n', ...
        validationResults.table.Check{i},validationResults.table.Pass(i), ...
        validationResults.table.MeasuredValue(i),validationResults.table.AcceptanceLimit(i));
end
fclose(fid);

save(fullfile(cfg.workspaceDir,'Project36_Measured_Workspace.mat'), ...
    'cfg','signals','filters','transformResults','filterResults','convResults', ...
    'convTypeResults','validationResults');
end

function save_figure(fig,basePath,cfg)
%SAVE_FIGURE Save 300-dpi PNG and editable MATLAB FIG where supported.

pngPath = [basePath '.png'];
print(fig,pngPath,'-dpng','-r300');

try
    savefig(fig,[basePath '.fig']);
catch
end

% PDF is useful for vector-quality insertion into reports when supported.
try
    print(fig,[basePath '.pdf'],'-dpdf','-painters');
catch
end

if strcmpi(cfg.showFigures,'off')
    close(fig);
end
end
