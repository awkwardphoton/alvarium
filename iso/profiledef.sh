# Appended to releng's profiledef.sh by scripts/build-iso; later lines win.
# scripts/build-iso also adds a file_permissions entry for every executable
# file in the Alvarium copy at /opt/alvarium, since mkarchiso resets modes.
iso_name="alvarium"
iso_label="ALVARIUM_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Alvarium"
iso_application="Alvarium install medium"
file_permissions+=(
  ["/usr/local/bin/alvarium-live-session"]="0:0:755"
  ["/usr/local/lib/alvarium/alvarium-boot-handoff"]="0:0:755"
)
