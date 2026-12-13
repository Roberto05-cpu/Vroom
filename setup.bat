@echo off
REM ===== Mobilo : installation (a lancer UNE fois, internet requis) =====
call flutter create . --platforms=web,android --project-name mobilo --org cm.mobilo || goto :err
call flutter pub get || goto :err
call dart run tool/post_setup.dart || goto :err
call dart run build_runner build --delete-conflicting-outputs || goto :err
echo.
echo === Installation terminee. Lancez run_web.bat ou run_android.bat ===
exit /b 0
:err
echo.
echo *** Une etape a echoue : lisez le message ci-dessus (voir README, Depannage) ***
exit /b 1
