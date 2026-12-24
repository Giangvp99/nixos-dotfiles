{ config, pkgs, ... }:
let
  sddm = config.services.displayManager.sddm;
  # Use the bundled Maldives theme with local Qt 6-compatible components.
  theme = pkgs.runCommand "boxes-sddm-theme" { } ''
    cp -rL ${sddm.package}/share/sddm/themes/maldives "$out"
    chmod -R u+w "$out"
    cd "$out"
    # Without this key SDDM requests the Qt 5 greeter and falls back.
    sed -i '/^\[SddmGreeterTheme\]$/a QtVersion=6' metadata.desktop
    grep -qx 'QtVersion=6' metadata.desktop
    mkdir components
    cp ${sddm.package}/lib/qt-6/qml/SddmComponents/*.qml components/
    cp angle-down.png components/
    sed -i -e 's/import SddmComponents 2.0/import "components"/' \
      -e 's/onLoginSucceeded: {/function onLoginSucceeded() {/' \
      -e 's/onLoginFailed: {/function onLoginFailed() {/' \
      -e 's/onInformationMessage: {/function onInformationMessage(message) {/' Main.qml
    sed -i 's/onCurrentLayoutChanged: combo.index = keyboard.currentLayout/function onCurrentLayoutChanged() { combo.index = keyboard.currentLayout }/' components/LayoutBox.qml
    sed -i 's/Keys.onPressed: {/Keys.onPressed: function(event) {/g; s/Keys.onReleased: {/Keys.onReleased: function(event) {/g; s/onWheel: {/onWheel: function(wheel) {/g' Main.qml components/*.qml
    sed -i '/property bool enabled: true/d; s/property alias implicit/implicit/' components/Button.qml
    sed -i 's/text: parent.modelItem.name/text: parent.modelItem ? parent.modelItem.name : ""/' components/ComboBox.qml
    sed -i 's|warning.png|${pkgs.adwaita-icon-theme}/share/icons/Adwaita/symbolic/status/dialog-warning-symbolic.svg|' components/PasswordBox.qml
  '';
in
{
  services.displayManager.sddm = {
    theme = toString theme;
    settings = {
      General.GreeterEnvironment = "QT_QUICK_BACKEND=software";
      Wayland.CompositorCommand = "${pkgs.coreutils}/bin/env LIBSEAT_BACKEND=logind ${sddm.wayland.compositorCommand} --renderer=pixman";
    };
  };
}
