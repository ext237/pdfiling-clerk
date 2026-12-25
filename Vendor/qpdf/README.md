# qpdf

The app runs qpdf to make PDFs smaller without quality loss (CLERK-014). These files are qpdf's own macOS builds,
joined into one universal program. `update.sh` downloads them, checks their checksums, and writes this folder.
The app build copies `qpdf` and `libqpdf.30.dylib` into `Contents/Helpers` and signs them (App/scripts/add-qpdf.sh).

Built into `libqpdf.30.dylib`: libjpeg-turbo and OpenSSL. `Credits.html` names all three for the About window.
