@del NESJump.o
@del NESJump.nes
@del NESJump.map.txt
@del NESJump.labels.txt
@del NESJump.nes.ram.nl
@del NESJump.nes.0.nl
@del NESJump.nes.1.nl
@del NESJump.nes.dbg
@echo.
@echo Compiling...
C:\School\Year_2\Semester_1\Apps\cc65\bin\ca65 NESJump.s -g -o build/NESJump.o
@IF ERRORLEVEL 1 GOTO failure
@echo.
@echo Linking...
C:\School\Year_2\Semester_1\Apps\cc65\bin\ld65 -o build/NESJump.nes -C NESJump.cfg build/NESJump.o -m build/NESJump.map.txt -Ln build/NESJump.labels.txt --dbgfile build/example.nes.dbg
@IF ERRORLEVEL 1 GOTO failure
@echo.
@echo Success!
build\NESJump.nes
@GOTO endbuild
:failure
@echo.
@echo Build error!
:endbuild