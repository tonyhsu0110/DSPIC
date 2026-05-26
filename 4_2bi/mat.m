%% Load previous FIR design result
load("/MATLAB Drive/matlab.mat")

%% Floating-point simulation for part (b)(i)

rng(0);                      % make random noise reproducible

L_fft = 8000;                % number of samples used for FFT
transient = length(c)-1;     % discard initial FIR transient
L_total = L_fft + transient; % total generated samples

n_idx = 0:L_total-1;         % sample index

%% Generate input signal x[n]
x = 1/sqrt(4) * sin(2*pi*700*n_idx/Fs) ...
  + 1/sqrt(4) * sin(2*pi*1300*n_idx/Fs) ...
  + 1/sqrt(4) * sin(2*pi*1800*n_idx/Fs) ...
  + 1/sqrt(4) * sin(2*pi*2200*n_idx/Fs);

%% Normalize x[n] to average signal power = 1
Px_before = mean(x.^2);
x = x / sqrt(Px_before);
Px_after = mean(x.^2);

fprintf("Input signal power before normalization = %.6f\n", Px_before);
fprintf("Input signal power after normalization  = %.6f\n", Px_after);

%% Generate random noise with power = -20 dB
noise_power = 10^(-20/10);     % -20 dB = 0.01

noise = randn(1, L_total);
noise = noise / sqrt(mean(noise.^2));     % normalize noise power to 1
noise = sqrt(noise_power) * noise;        % scale noise power to 0.01

Pn = mean(noise.^2);
fprintf("Noise power = %.6f\n", Pn);

%% Noisy input
u = x + noise;

%% FIR filtering
y_full = filter(c, 1, u);

%% Discard initial transient and take L_fft samples
u_ss = u(transient+1 : transient+L_fft);
y_ss = y_full(transient+1 : transient+L_fft);

%% Spectrum analysis
Nfft = L_fft;

U = fft(u_ss, Nfft);
Y = fft(y_ss, Nfft);

freq_axis = (0:Nfft/2-1) * Fs / Nfft;

U_mag = abs(U(1:Nfft/2));
Y_mag = abs(Y(1:Nfft/2));

% Normalize spectra using the maximum input spectrum magnitude
U_db = 20*log10(U_mag / max(U_mag) + eps);
Y_db = 20*log10(Y_mag / max(U_mag) + eps);

%% Filter frequency response
[H, freq_H] = freqz(c, 1, Nfft/2, Fs);
H_db = 20*log10(abs(H) + eps);

%% Plot input spectrum, output spectrum, and filter response
figure;

p1 = plot(freq_axis, U_db, 'LineWidth', 0.7);
hold on;
grid on;

p2 = plot(freq_axis, Y_db, 'LineWidth', 0.7);
p3 = plot(freq_H, H_db, 'k--', 'LineWidth', 1.2);

xline(fp, 'r--', 'f_p = 1.5 kHz');
xline(fs, 'm--', 'f_s = 2.0 kHz');
p4 = yline(-30, 'r:', '-30 dB mask', 'LineWidth', 1.2);

xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title('Input Spectrum, Output Spectrum, and FIR Frequency Response');

legend([p1 p2 p3 p4], ...
       'Input spectrum x[n] + noise[n]', ...
       'Output spectrum y[n]', ...
       'FIR frequency response', ...
       '-30 dB mask', ...
       'Location', 'best');

xlim([0 Fs/2]);
ylim([-80 10]);