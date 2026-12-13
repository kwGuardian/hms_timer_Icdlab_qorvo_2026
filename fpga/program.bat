@echo off
REM ============================================================================
REM program.bat - nap bitstream xuong DE2-70 qua USB-Blaster tren kit
REM   program.bat        -> JTAG: nap .sof vao FPGA (mat khi tat nguon)
REM                         cong tac RUN/PROG o vi tri RUN
REM   program.bat as     -> AS  : nap .pof vao EPCS16 (giu khi tat nguon)
REM                         cong tac RUN/PROG o vi tri PROG, nap xong gat ve RUN
REM                         roi tat/bat nguon kit
REM ============================================================================
cd /d "%~dp0"
if exist "C:\altera\13.0sp1\quartus\bin64\quartus_pgm.exe" (
    set "PATH=C:\altera\13.0sp1\quartus\bin64;%PATH%"
) else if exist "C:\altera\13.0sp1\quartus\bin\quartus_pgm.exe" (
    set "PATH=C:\altera\13.0sp1\quartus\bin;%PATH%"
)
quartus_pgm -l
if /i "%1"=="as" (
    quartus_pgm -c "USB-Blaster" -m AS -o "pv;output_files\hms_timer_de2_70.pof"
) else (
    quartus_pgm -c "USB-Blaster" -m JTAG -o "p;output_files\hms_timer_de2_70.sof"
)
