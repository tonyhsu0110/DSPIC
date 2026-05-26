fp = 1500;
fs = 2000;
Fs = 8000;

delta_s = 10^(-30/20);
delta_p = delta_s;

[n, f, a, w] = firpmord([fp fs], [1 0], [delta_p delta_s], Fs);

c = firpm(n, f, a, w);
disp(c.')

%% ----------------------------------------------------------------
[H, freq] = freqz(c, 1, 4096, Fs);

Hmag = abs(H);
Hdb = 20*log10(Hmag + eps);

figure;
plot(freq, Hdb, 'LineWidth', 1.5);
grid on;
hold on;

xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title('2a ii dB');

%% mask
pass_upper = 20*log10(1 + delta_p);
plot([0 fp], [pass_upper pass_upper], 'r--', 'LineWidth', 1.5);
pass_lower = 20*log10(1 - delta_p);
plot([0 fp], [pass_lower pass_lower], 'g--', 'LineWidth', 1.5);
stop_upper = 20*log10(delta_s);
plot([fs Fs/2], [stop_upper stop_upper], 'm--', 'LineWidth', 1.5);

%% edge freq
xline(fp, 'k--', 'f_p = 1.5 kHz');
xline(fs, 'k--', 'f_s = 2.0 kHz');

ylim([-80 5]);
xlim([0 Fs/2]);

legend('FIR Frequency Response', ...
    'Passband Upper Mask', ...
    'Passband Lower Mask', ...
    'Stopband Mask', ...
    'Location', 'best');

%% ----------------------------------------------------------------
[H, freq] = freqz(c, 1, 4096, Fs);
Hmag = abs(H);
figure;
plot(freq, Hmag, 'LineWidth', 1.5);
grid on;
hold on;

xlabel('Frequency (Hz)');
ylabel('|H(e^{j\omega})|');
title('2a ii mag');

plot([0 fp], [1+delta_p 1+delta_p], 'r--', 'LineWidth', 1.5);
plot([0 fp], [1-delta_p 1-delta_p], 'g--', 'LineWidth', 1.5);
plot([fs Fs/2], [delta_s delta_s], 'm--', 'LineWidth', 1.5);

xline(fp, 'k--', 'f_p = 1.5 kHz');
xline(fs, 'k--', 'f_s = 2.0 kHz');

ylim([0 1.2]);
xlim([0 Fs/2]);

legend('FIR Frequency Response', ...
    'Passband Upper Mask', ...
    'Passband Lower Mask', ...
    'Stopband Mask', ...
    'Location', 'best');