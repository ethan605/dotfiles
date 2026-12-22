{ pkgs, ... }:

let
  base = with pkgs; [
    bash
    chezmoi
    coreutils
    diffutils
    direnv
    eza
    fd
    findutils
    fzf
    gnugrep
    gnused
    gnutar
    mise
    neovim
    ripgrep
    starship
    wget
    zoxide
    zsh
  ];

  docs = with pkgs; [
    bat
    bat-extras.core
    less
    man
    man-db
    tlrc
    vivid
  ];

  cloud-native = with pkgs; [
    argo-rollouts
    devpod
    k9s
    kubecolor
    kubectx
    orbstack
  ];

  svc = with pkgs; [
    delta
    git
    git-lfs
  ];

  devel =
    with pkgs;
    [
      cppcheck
      dpkg # for nucbian
      ffmpeg
      httpie
      hyperfine
      imagemagick
      jq
      nil # nil depends on nix, so installing here instead of Mason
      nixfmt
      nixfmt-tree
      parallel
      qrencode
      viddy
      watch
      yq
      zbar
    ]
    ++ docs
    ++ cloud-native
    ++ svc;

  archives = with pkgs; [
    lzip
    p7zip
    unar
    xz
    zip
  ];

  openpgp = with pkgs; [
    # gpg, gpg-agent, and gpg-related
    gnupg
    gpgme.dev
    libassuan
    pinentry_mac

    opensc
    openpgp-card-tools

    keybase
    openssh
    yubikey-manager

    (
      # UNIX Password Store
      pass.withExtensions (exts: [
        exts.pass-otp
        exts.pass-update
      ])
    )
  ];

  media = with pkgs; [
    blueutil
    iina
    mpc
    mpd
    switchaudio-osx
  ];

  cli = archives ++ openpgp ++ media;

  tui = with pkgs; [
    aria2
    bottom
    duf
    gdu
    jless
    neo
    pipes-rs
    smug
    tmux
    vifm
  ];

  gui = with pkgs; [
    aerospace
    alacritty
    appcleaner
    ghostty-bin
    syncthing-macos
  ];
in
{
  fonts.packages = with pkgs; [
    nunito-sans
    roboto-mono
    source-code-pro
    self-host-fonts
  ];

  programs.zsh = {
    enable = true;
    enableBashCompletion = false;
    enableGlobalCompInit = false;
    promptInit = "";
  };

  # Homebrew for GUI aps
  homebrew = {
    enable = true;

    onActivation = {
      autoUpdate = true;
      cleanup = "zap";
      upgrade = true;
    };

    casks = [
      "airflow"
      "contexts"
      "firefox"
      "grammarly-desktop"
      "homerow"
      "karabiner-elements" # can't use services.karabiner-elements
      "keybase"
      "linear"
      "logi-options+"
      "macshot"
      "megasync"
      "openchamber"
      "telegram"
      "whatsapp"

      # "logitune"
    ];
  };

  environment = {
    enableAllTerminfo = true;
    pathsToLink = [
      "/include"
      "/lib"
    ];
    shells = [ pkgs.zsh ];
    systemPackages =
      base
      ++ devel
      ++ cli
      ++ tui
      ++ gui
      ++ [
        pkgs.file.out
        pkgs.libyaml.out
        pkgs.libyaml.dev
        pkgs.pcre2.out
      ];

    variables =
      let
        root = "/run/current-system/sw";
        header_paths = "${root}/include";
        lib_paths = "${root}/lib";
      in
      {
        CPATH = header_paths;
        DYLD_FALLBACK_LIBRARY_PATH = lib_paths;
        # DYLD_LIBRARY_PATH = lib_paths; # SIP strips this for protected binaries
        LIBRARY_PATH = lib_paths;
        PKG_CONFIG_PATH = "${header_paths}/pkgconfig";
      };
  };
}
