%% Step 1: Generate noisy input and floating-point reference

load("/MATLAB Drive/matlab.mat")

rng(0);                      % make random noise reproducible

L_fft = 8000;                % number of samples used for SQNR
transient = length(c)-1;     % discard initial FIR transient
L_total = L_fft + transient; % total generated samples

n_idx = 0:L_total-1;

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

%% Floating-point reference output
y_float_full = filter(c, 1, u);

%% Discard initial transient
u_ss = u(transient+1 : transient+L_fft);
y_float = y_float_full(transient+1 : transient+L_fft);

fprintf("Step 1 complete: noisy input and floating-point reference are generated.\n");


%% Step 2: Sweep input word length W_x

%% Determine integer word length for input u[n]
max_u_abs = max(abs(u));
I_x = ceil(log2(max_u_abs + eps)) + 1;   % include sign bit
I_x = max(I_x, 1);

fprintf("Maximum input magnitude = %.6f\n", max_u_abs);
fprintf("Input integer word length I_x = %d bits\n", I_x);

%% Sweep total input word length
W_x_list = I_x:24;
SQNR_x_list = zeros(size(W_x_list));

for wi = 1:length(W_x_list)

    W_x = W_x_list(wi);
    F_x = W_x - I_x;

    step_x = 2^(-F_x);
    xmin_x = -2^(I_x-1);
    xmax_x =  2^(I_x-1) - step_x;

    %% Quantize input u[n]
    u_q = round(u / step_x) * step_x;
    u_q = min(max(u_q, xmin_x), xmax_x);

    %% Use floating-point coefficients and floating-point FIR
    %% This isolates the effect of input quantization
    y_xq_full = filter(c, 1, u_q);
    y_xq = y_xq_full(transient+1 : transient+L_fft);

    %% SQNR calculation
    error_x = y_float - y_xq;

    signal_power = sum(y_float.^2);
    quant_noise_power = sum(error_x.^2);

    SQNR_x_list(wi) = 10*log10(signal_power / quant_noise_power);

end

%% Plot SQNR versus input word length
figure;
plot(W_x_list, SQNR_x_list, '-o', 'LineWidth', 1.5);
grid on;

xlabel('Input Word Length W_x (bits)');
ylabel('SQNR (dB)');
title('SQNR versus Input Word Length');

%% Print result table
disp(table(W_x_list.', SQNR_x_list.', ...
    'VariableNames', {'Input_Word_Length_bits', 'SQNR_dB'}));

fprintf("Step 2 complete: input word length sweep is finished.\n");


%% Step 3: Sweep coefficient word length W_c

%% Select input word length from Step 2
W_x_selected = 16;

%% Quantize input u[n] using selected W_x
max_u_abs = max(abs(u));
I_x = ceil(log2(max_u_abs + eps)) + 1;   % include sign bit
I_x = max(I_x, 1);

F_x = W_x_selected - I_x;
step_x = 2^(-F_x);
xmin_x = -2^(I_x-1);
xmax_x =  2^(I_x-1) - step_x;

u_q_selected = round(u / step_x) * step_x;
u_q_selected = min(max(u_q_selected, xmin_x), xmax_x);

fprintf("Selected input fixed-point format: W_x = %d, I_x = %d, F_x = %d\n", ...
        W_x_selected, I_x, F_x);

%% Determine integer word length for coefficients c[k]
max_c_abs = max(abs(c));
I_c = ceil(log2(max_c_abs + eps)) + 1;   % include sign bit
I_c = max(I_c, 1);

fprintf("Maximum coefficient magnitude = %.6f\n", max_c_abs);
fprintf("Coefficient integer word length I_c = %d bits\n", I_c);

%% Sweep total coefficient word length
W_c_list = I_c:24;
SQNR_c_list = zeros(size(W_c_list));

for wi = 1:length(W_c_list)

    W_c = W_c_list(wi);
    F_c = W_c - I_c;

    step_c = 2^(-F_c);
    xmin_c = -2^(I_c-1);
    xmax_c =  2^(I_c-1) - step_c;

    %% Quantize coefficients c[k]
    c_q = round(c / step_c) * step_c;
    c_q = min(max(c_q, xmin_c), xmax_c);

    %% FIR filtering using quantized input and quantized coefficients
    %% MAC is not yet quantized in this step
    y_cq_full = filter(c_q, 1, u_q_selected);
    y_cq = y_cq_full(transient+1 : transient+L_fft);

    %% SQNR calculation
    error_c = y_float - y_cq;

    signal_power = sum(y_float.^2);
    quant_noise_power = sum(error_c.^2);

    SQNR_c_list(wi) = 10*log10(signal_power / quant_noise_power);

end

%% Plot SQNR versus coefficient word length
figure;
plot(W_c_list, SQNR_c_list, '-o', 'LineWidth', 1.5);
grid on;

xlabel('Coefficient Word Length W_c (bits)');
ylabel('SQNR (dB)');
title('SQNR versus Coefficient Word Length');

%% Print result table
disp(table(W_c_list.', SQNR_c_list.', ...
    'VariableNames', {'Coefficient_Word_Length_bits', 'SQNR_dB'}));

fprintf("Step 3 complete: coefficient word length sweep is finished.\n");


%% Step 4: Sweep MAC word length W_mac

%% Selected word lengths from Step 2 and Step 3
W_x_selected = 16;
W_c_selected = 18;

%% Quantize input u[n] using selected W_x
max_u_abs = max(abs(u));
I_x = ceil(log2(max_u_abs + eps)) + 1;   % include sign bit
I_x = max(I_x, 1);

F_x = W_x_selected - I_x;
step_x = 2^(-F_x);
xmin_x = -2^(I_x-1);
xmax_x =  2^(I_x-1) - step_x;

u_q_selected = round(u / step_x) * step_x;
u_q_selected = min(max(u_q_selected, xmin_x), xmax_x);

fprintf("Selected input fixed-point format: W_x = %d, I_x = %d, F_x = %d\n", ...
        W_x_selected, I_x, F_x);

%% Quantize coefficients c[k] using selected W_c
max_c_abs = max(abs(c));
I_c = ceil(log2(max_c_abs + eps)) + 1;   % include sign bit
I_c = max(I_c, 1);

F_c = W_c_selected - I_c;
step_c = 2^(-F_c);
xmin_c = -2^(I_c-1);
xmax_c =  2^(I_c-1) - step_c;

c_q_selected = round(c / step_c) * step_c;
c_q_selected = min(max(c_q_selected, xmin_c), xmax_c);

fprintf("Selected coefficient fixed-point format: W_c = %d, I_c = %d, F_c = %d\n", ...
        W_c_selected, I_c, F_c);

%% Determine integer word length for MAC
% Estimate maximum partial accumulation value using quantized input and coefficients
max_mac_abs = 0;

for n = 1:L_total
    acc = 0;
    for k = 1:length(c_q_selected)
        idx = n - k + 1;
        if idx >= 1
            acc = acc + c_q_selected(k) * u_q_selected(idx);
            max_mac_abs = max(max_mac_abs, abs(acc));
        end
    end
end

I_mac = ceil(log2(max_mac_abs + eps)) + 1;  % include sign bit
I_mac = max(I_mac, 1);

fprintf("Maximum MAC magnitude = %.6f\n", max_mac_abs);
fprintf("MAC integer word length I_mac = %d bits\n", I_mac);

%% Sweep total MAC word length
W_mac_list = max(I_mac, 4):24;
SQNR_mac_list = zeros(size(W_mac_list));

for wi = 1:length(W_mac_list)

    W_mac = W_mac_list(wi);
    F_mac = W_mac - I_mac;

    step_mac = 2^(-F_mac);
    xmin_mac = -2^(I_mac-1);
    xmax_mac =  2^(I_mac-1) - step_mac;

    y_fixed_full = zeros(1, L_total);

    %% Fixed-point FIR simulation with quantized input, coefficients, and MAC
    for n = 1:L_total

        acc = 0;

        for k = 1:length(c_q_selected)

            idx = n - k + 1;

            if idx >= 1

                %% Fixed-point multiplication
                product = c_q_selected(k) * u_q_selected(idx);

                %% Quantize multiplier output to MAC word length
                product_q = round(product / step_mac) * step_mac;
                product_q = min(max(product_q, xmin_mac), xmax_mac);

                %% Accumulate
                acc = acc + product_q;

                %% Quantize accumulator output to MAC word length
                acc = round(acc / step_mac) * step_mac;
                acc = min(max(acc, xmin_mac), xmax_mac);

            end
        end

        y_fixed_full(n) = acc;
    end

    %% Discard initial transient
    y_fixed = y_fixed_full(transient+1 : transient+L_fft);

    %% SQNR calculation
    error_mac = y_float - y_fixed;

    signal_power = sum(y_float.^2);
    quant_noise_power = sum(error_mac.^2);

    SQNR_mac_list(wi) = 10*log10(signal_power / quant_noise_power);

end

%% Plot SQNR versus MAC word length
figure;
plot(W_mac_list, SQNR_mac_list, '-o', 'LineWidth', 1.5);
grid on;

xlabel('MAC Word Length W_{MAC} (bits)');
ylabel('SQNR (dB)');
title('SQNR versus MAC Word Length');

xlim([min(W_mac_list) max(W_mac_list)]);
ylim([0 100]);

%% Print result table
disp(table(W_mac_list.', SQNR_mac_list.', ...
    'VariableNames', {'MAC_Word_Length_bits', 'SQNR_dB'}));

fprintf("Step 4 complete: MAC word length sweep is finished.\n");
