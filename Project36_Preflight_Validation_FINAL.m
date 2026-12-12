function Project36_Preflight_Validation_FINAL
%% PROJECT 36 - PREFLIGHT VALIDATION
% Student: Deven Gaikwad
% Run this file BEFORE the complete benchmark.

clc;
fprintf('\n===============================================================\n');
fprintf(' PROJECT 36 - PREFLIGHT VALIDATION\n');
fprintf('===============================================================\n');
fprintf('MATLAB version : %s\n',version);
try
    fprintf('MATLAB release : %s\n',version('-release'));
catch
end
fprintf('Computer       : %s\n\n',computer);

required = {'fft','ifft','filter','fir1','butter','freqz','grpdelay','zplane'};
allFunctionsPresent = true;
for i = 1:numel(required)
    present = exist(required{i},'file') ~= 0 || exist(required{i},'builtin') ~= 0;
    fprintf('%-12s : %s\n',required{i},pass_text(present));
    allFunctionsPresent = allFunctionsPresent && present;
end

if ~allFunctionsPresent
    error('Required DSP functions are missing. Confirm Signal Processing Toolbox installation/licensing.');
end

fprintf('\n--- Numerical sanity tests ---\n');

% Test 1: known 4-point DFT
x = [1 2 0 0].';
Xd = direct_dft_test(x);
Xexpected = [3;1-2j;-1;1+2j];
errDFT = max(abs(Xd-Xexpected));
passDFT = errDFT < 1e-12;
fprintf('Known DFT test      : %s (max error %.3e)\n',pass_text(passDFT),errDFT);

% Test 2: FFT-based linear convolution
x2 = [1 2].';
h2 = [1 2 4].';
L = numel(x2)+numel(h2)-1;
Nfft = 2^nextpow2(L);
yFFT = real(ifft(fft(x2,Nfft).*fft(h2,Nfft)));
yFFT = yFFT(1:L);
yExpected = [1;4;8;8];
errConv = max(abs(yFFT-yExpected));
passConv = errConv < 1e-12;
fprintf('Fast-convolution test: %s (max error %.3e)\n',pass_text(passConv),errConv);

% Test 3: FIR symmetry
Fs = 2000; Fc = 500; Wn = Fc/(Fs/2);
bFIR = fir1(64,Wn,'low',hamming(65));
symErr = max(abs(bFIR-fliplr(bFIR)));
passFIR = symErr < 1e-12;
fprintf('FIR symmetry test   : %s (error %.3e)\n',pass_text(passFIR),symErr);

% Test 4: IIR stability
[~,aIIR] = butter(6,Wn,'low');
maxPoleRadius = max(abs(roots(aIIR)));
passIIR = maxPoleRadius < 1;
fprintf('IIR stability test  : %s (max pole radius %.6f)\n',pass_text(passIIR),maxPoleRadius);

allPass = passDFT && passConv && passFIR && passIIR;
fprintf('\n===============================================================\n');
if allPass
    fprintf(' ALL PREFLIGHT VALIDATION TESTS PASSED.\n');
    fprintf(' You may now run: Project36_Comparative_DSP_Benchmark_FINAL\n');
else
    fprintf(' PREFLIGHT FAILED. Do not run the final benchmark until corrected.\n');
end
fprintf('===============================================================\n\n');
end

function X = direct_dft_test(x)
x = x(:);
N = numel(x);
n = 0:N-1;
W = exp(-1j*2*pi/N);
D = W.^(n.'*n);
X = D*x;
end

function s = pass_text(tf)
if tf
    s = 'PASS';
else
    s = 'FAIL';
end
end
