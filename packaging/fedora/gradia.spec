Name: gradia
Version: %{gradia_version}
Release: 1
Summary: Make your screenshots ready for the world
License: GPL-3.0-or-later
URL: https://gradia.alexandervanhee.be/
BuildRequires: desktop-file-utils
Requires: desktop-file-utils
Recommends: tesseract

%description
Gradia helps you quickly prepare your screenshots for sharing by fixing
common issues like transparency and awkward sizing, with options to add
backgrounds, adjust aspect ratios, and annotate images.

%install
mkdir -p %{buildroot}
cp -a %{stage_dir}/. %{buildroot}/
install -Dm644 %{desktop_src}/COPYING %{buildroot}%{_docdir}/gradia/COPYING
desktop-file-validate %{buildroot}%{_datadir}/applications/be.alexandervanhee.gradia.desktop

%files
%{_bindir}/gradia
%{_bindir}/gradia-daemon
%{_datadir}/applications/be.alexandervanhee.gradia.desktop
%{_datadir}/dbus-1/services/be.alexandervanhee.gradia.service
%{_datadir}/dbus-1/services/be.alexandervanhee.gradia.Daemon.service
%{_datadir}/glib-2.0/schemas/be.alexandervanhee.gradia.gschema.xml
%{_datadir}/icons/hicolor/scalable/apps/be.alexandervanhee.gradia.svg
%{_datadir}/icons/hicolor/symbolic/apps/be.alexandervanhee.gradia-symbolic.svg
%{_datadir}/metainfo/be.alexandervanhee.gradia.metainfo.xml
%{_datadir}/fonts/Caveat-VariableFont_wght.ttf
%{_datadir}/fonts/LICENSE-OFL.txt
%{_datadir}/locale/*/LC_MESSAGES/gradia.mo
%dir %{_docdir}/gradia
%{_docdir}/gradia/COPYING