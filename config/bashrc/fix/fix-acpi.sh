#!/bin/bash
# fix-acpi - Parche ACPI ASUS ZenBook UX481FL
# Inyecta SSDT override (DPTF flags: DPPP, DPAP, RFIM...) via initrd table override
# y anade acpi_osi=Linux a GRUB. Re-ejecutable e idempotente.
# Uso: sudo bash fix-acpi.sh
set -e

[ "$(id -u)" = "0" ] || { echo "ERROR: ejecutar con sudo"; exit 1; }
command -v iasl >/dev/null 2>&1 || { apt-get update -qq && apt-get install -y -qq acpica-tools; }

KV="$(uname -r)"
AML="/boot/fix-acpi-ssdt.aml"
CPIO="/boot/fix-acpi-override.cpio"
INITRD="/boot/initrd.img-$KV"
[ -f "$INITRD" ] || { echo "ERROR: initrd no encontrado: $INITRD"; exit 1; }
command -v lsinitramfs >/dev/null 2>&1 || { echo "ERROR: falta lsinitramfs (initramfs-tools)"; exit 1; }

echo "== Fix ACPI UX481FL - kernel $KV =="
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

cat > "$TMP/fix.dsl" << 'DSL'
DefinitionBlock ("", "SSDT", 2, "OEM", "DPTF_FIX", 0x00000001)
{
    Name (DPAP, Zero)  Name (DPCP, Zero)  Name (RFIM, Zero)
    Name (PBPE, Zero)  Name (APPE, Zero)  Name (VSPE, Zero)
    Name (PIDE, Zero)  Name (ATPC, Zero)  Name (PTPC, Zero)
}
DSL
iasl -p "$TMP/fix" "$TMP/fix.dsl" >/dev/null 2>&1 ||
    { echo "ERROR: iasl no pudo compilar el override"; exit 1; }
install -m 644 "$TMP/fix.aml" "$AML"
echo "   Override: $AML"

mkdir -p "$TMP/kernel/firmware/acpi"
cp "$AML" "$TMP/kernel/firmware/acpi/"
( cd "$TMP" && find kernel | cpio -o -H newc 2>/dev/null ) > "$CPIO"

if lsinitramfs "$INITRD" 2>/dev/null | grep -q 'kernel/firmware/acpi/fix-acpi-ssdt.aml'; then
    echo "   Initrd: override ACPI ya presente (sin cambios)"
else
    # Backup del initrd actual (antes de inyectar). No se reutiliza como base
    # en re-ejecuciones: eso pisaria un initrd regenerado mas nuevo.
    [ -f "$INITRD.bak-acpi-fix" ] || { cp "$INITRD" "$INITRD.bak-acpi-fix"; echo "   Respaldo: $INITRD.bak-acpi-fix"; }
    cat "$CPIO" "$INITRD" > "$INITRD.new" && mv "$INITRD.new" "$INITRD"
    chmod 644 "$INITRD"
    echo "   Initrd actualizado"
fi

if ! grep -q "acpi_osi=Linux" /etc/default/grub 2>/dev/null; then
    cp /etc/default/grub /etc/default/grub.bak-acpi-fix
    if grep -q '^GRUB_CMDLINE_LINUX=' /etc/default/grub; then
        sed -i 's/^GRUB_CMDLINE_LINUX="\(.*\)"/GRUB_CMDLINE_LINUX="\1 acpi_osi=Linux"/' /etc/default/grub
    else
        echo 'GRUB_CMDLINE_LINUX="acpi_osi=Linux"' >> /etc/default/grub
    fi
    grep -q "acpi_osi=Linux" /etc/default/grub || { echo "ERROR: no se pudo editar /etc/default/grub"; exit 1; }
    update-grub || echo "   AVISO: update-grub fallo; ejecutalo a mano"
    echo "   GRUB: anadido acpi_osi=Linux"
else
    echo "   GRUB: acpi_osi=Linux ya presente"
fi

trap - EXIT
echo "== Listo. Verifica: sudo dmesg | grep -i 'Table Upgrade\\|AE_NOT_FOUND'"
echo "   Rollback: sudo cp $INITRD.bak-acpi-fix $INITRD"
