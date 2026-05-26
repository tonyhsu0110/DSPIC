$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$envScript = Join-Path (Split-Path -Parent $root) 'verilator-env.ps1'

powershell -ExecutionPolicy Bypass -File $envScript -Command "cd /c/Users/Tony/Desktop/1142/dspic/HW4_1; rm -rf obj_dir; mkdir -p .tmp; export PATH=/ucrt64/bin:/usr/bin:`$PATH; export VERILATOR_ROOT=C:/msys64/ucrt64/share/verilator; export TMPDIR=/c/Users/Tony/Desktop/1142/dspic/HW4_1/.tmp; export TMP=/c/Users/Tony/Desktop/1142/dspic/HW4_1/.tmp; export TEMP=/c/Users/Tony/Desktop/1142/dspic/HW4_1/.tmp; verilator --binary bw_multiplier_7x5.sv tb_bw_multiplier_7x5.sv --top-module tb_bw_multiplier_7x5 -CFLAGS '-D_GLIBCXX_USE_CXX11_ABI=0'; ./obj_dir/Vtb_bw_multiplier_7x5"
