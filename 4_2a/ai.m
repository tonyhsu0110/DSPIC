fp = 1500;
fs = 2000;
Fs = 8000;

delta_s = 10^(-30/20);
delta_p = delta_s;

[n, f, a, w] = firpmord([fp fs], [1 0], [delta_p delta_s], Fs);

c = firpm(n, f, a, w);
disp(c.')