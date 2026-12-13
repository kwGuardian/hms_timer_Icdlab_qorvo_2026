@echo off
REM ============================================================================
REM build.bat - tong hop + place&route + tao .sof/.pof cho DE2-70
REM   Yeu cau: Quartus II 13.0 SP1 (co Cyclone II), thu muc bin co trong PATH
REM   (vd: C:\altera\13.0sp1\quartus\bin64)
REM ============================================================================
cd /d "%~dp0"
attrib -R .
attrib -R * /S /D
if exist "C:\altera\13.0sp1\quartus\bin64\quartus_sh.exe" (
    set "PATH=C:\altera\13.0sp1\quartus\bin64;%PATH%"
) else if exist "C:\altera\13.0sp1\quartus\bin\quartus_sh.exe" (
    set "PATH=C:\altera\13.0sp1\quartus\bin;%PATH%"
)
quartus_sh --flow compile hms_timer_de2_70
if errorlevel 1 (
    echo [FAIL] Bien dich loi - xem output_files\*.rpt
    exit /b 1
)
echo [OK] output_files\hms_timer_de2_70.sof  (nap JTAG)
echo [OK] output_files\hms_timer_de2_70.pof  (nap AS vao EPCS16)
