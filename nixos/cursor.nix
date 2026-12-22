# The Artemis cursors, drawn by home/cursor/cursor.py.
{ runCommand, python3, xcursorgen }:

runCommand "artemis-cursors"
  { nativeBuildInputs = [ (python3.withPackages (p: [ p.pillow ])) xcursorgen ]; } ''
  mkdir -p $out/share/icons
  python3 ${../home/cursor/cursor.py} $out/share/icons/Artemis
''
