{
  description = "Kinton runtime with matching Qt multimedia and image codecs";
  inputs.nixpkgs.url = "nixpkgs";
  outputs = { self, nixpkgs }: {
    packages = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        qt = pkgs.qt6;
        qs = pkgs.runCommand "kinton-quickshell" {
          nativeBuildInputs = [ pkgs.makeWrapper ];
        } ''
          mkdir -p $out/bin
          makeWrapper ${pkgs.quickshell}/bin/quickshell $out/bin/qs \
            --prefix NIXPKGS_QT6_QML_IMPORT_PATH : "${qt.qtmultimedia}/lib/qt-6/qml" \
            --prefix QT_PLUGIN_PATH : "${qt.qtmultimedia}/lib/qt-6/plugins:${qt.qtimageformats}/lib/qt-6/plugins"
        '';
        runtime = pkgs.buildEnv {
          name = "kinton-runtime";
          paths = [ qs ] ++ (with pkgs; [
            bash coreutils curl ffmpeg fontconfig jq matugen python3 gnugrep gnused
          ]);
          pathsToLink = [ "/bin" ];
        };
      in { inherit runtime; default = runtime; });
  };
}
