class Mpv < Formula
  desc "Media player based on MPlayer and mplayer2"
  homepage "https://mpv.io"
  license all_of: ["GPL-2.0-or-later", "LGPL-2.1-or-later"]
  compatibility_version 1
  head "https://github.com/mpv-player/mpv.git", branch: "master"

  stable do
    url "https://github.com/mpv-player/mpv/archive/refs/tags/v0.41.0.tar.gz"
    sha256 "ee21092a5ee427353392360929dc64645c54479aefdb5babc5cfbb5fad626209"

    # Backport support for Vapoursynth 74+
    patch do
      url "https://github.com/mpv-player/mpv/commit/75b2ccfeb1ce4ed5a40ac9860fa74f3d1265e13f.patch?full_index=1"
      sha256 "3906b98b02071a0d5747a400406494ca69cef7afd8d3eee4a99fdbe40dc90c1f"
    end
  end

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "docutils" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => [:build, :test]
  depends_on "python@3.14" => :build
  depends_on xcode: :build

  depends_on "jpeg-turbo"
  depends_on "kenshinnguyen/tap/ffmpeg"
  depends_on "kenshinnguyen/tap/libass"
  depends_on "kenshinnguyen/tap/libplacebo"
  depends_on "libarchive"
  depends_on "libbluray"
  depends_on "libdvdnav"
  depends_on "libsamplerate"
  depends_on "little-cms2"
  depends_on "luajit"
  depends_on "mujs"
  depends_on "rubberband"
  depends_on "uchardet"
  depends_on "vapoursynth"
  depends_on "vulkan-loader"
  depends_on "yt-dlp"
  depends_on "zimg"
  depends_on "zlib"

  depends_on "sdl2-compat" => :optional

  on_macos do
    depends_on "molten-vk"
    depends_on "coreutils" => :recommended
    depends_on "dockutil" => :recommended
    depends_on "tag" => :recommended
  end

  on_linux do
    depends_on "alsa-lib"
    depends_on "libva"
    depends_on "libvdpau"
    depends_on "libx11"
    depends_on "libxext"
    depends_on "libxfixes"
    depends_on "libxkbcommon"
    depends_on "libxpresent"
    depends_on "libxrandr"
    depends_on "libxscrnsaver"
    depends_on "libxv"
    depends_on "mesa"
    depends_on "pulseaudio"
    depends_on "wayland"
    depends_on "wayland-protocols" => :no_linkage # needed by mpv.pc
    depends_on "zlib-ng-compat"
  end

  conflicts_with cask: "stolendata-mpv", because: "both install `mpv` binaries"

  def install
    # Tune for the machine doing the build; this tap never ships bottles.
    optflags = Hardware::CPU.arm? ? "-mcpu=native" : "-march=native -mtune=native"
    # `-Ofast` implies `-ffast-math`, which breaks IEEE semantics that the
    # audio/video code paths rely on. Set HOMEBREW_TAP_FAST_MATH=1 to opt in.
    optflags += ENV["HOMEBREW_TAP_FAST_MATH"] ? " -Ofast" : " -O3"

    # Set these through the environment rather than `-Dc_args`: a `-Dc_args` on
    # the command-line *replaces* the value Meson derives from CFLAGS, which
    # would drop the flags Homebrew injects. OBJCFLAGS matters on macOS, where
    # the Cocoa/VideoToolbox backends are Objective-C.
    ENV.append "CFLAGS", optflags
    ENV.append "CXXFLAGS", optflags
    ENV.append "OBJCFLAGS", optflags if OS.mac?

    # Every feature backed by a declared dependency is pinned to `enabled` so a
    # missing library fails the build instead of silently dropping support, and
    # everything undeclared is pinned to `disabled` so the build cannot pick up
    # a stray keg it would then link against without depending on it.
    args = %W[
      --sysconfdir=#{etc}
      --default-library=both
      -Db_lto=true
      -Dbuild-date=false
      -Dlibmpv=true

      -Dcdda=disabled
      -Ddvdnav=enabled
      -Djavascript=enabled
      -Djpeg=enabled
      -Dlcms2=enabled
      -Dlibarchive=enabled
      -Dlibavdevice=enabled
      -Dlibbluray=enabled
      -Dlua=luajit
      -Dmanpage-build=enabled
      -Drubberband=enabled
      -Duchardet=enabled
      -Dvapoursynth=enabled
      -Dvulkan=enabled
      -Dzimg=enabled
      -Dzlib=enabled
    ]
    args << (build.with?("sdl2-compat") ? "-Dsdl2-gamepad=enabled" : "-Dsdl2-gamepad=disabled")

    if OS.mac?
      args += %w[
        -Dcocoa=enabled
        -Dcoreaudio=enabled
        -Davfoundation=enabled
        -Dgl-cocoa=enabled
        -Dswift-build=enabled
        -Dvideotoolbox-gl=enabled
        -Dvideotoolbox-pl=enabled
        -Dmacos-cocoa-cb=enabled
        -Dmacos-media-player=enabled
        -Dmacos-touchbar=enabled
        -Dmacos-bundle-category=games
      ]
      args << "-Dswift-flags=-O -wmo"
    end

    if OS.linux?
      args += %w[
        -Degl=enabled
        -Dwayland=enabled
        -Dx11=enabled
      ]
    end

    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "compile", "-C", "build", "macos-bundle", "--verbose" if OS.mac?
    system "meson", "install", "-C", "build"
    bash_completion.install share/"bash-completion/completions/mpv"
    prefix.install "build/mpv.app" if OS.mac?

    return unless OS.mac?

    # `pkg-config --libs mpv` includes libarchive, but that package is
    # keg-only so it needs to look for the pkgconfig file in libarchive's opt
    # path.
    libarchive = formula_opt_prefix("libarchive")
    inreplace lib/"pkgconfig/mpv.pc",
              /^Requires\.private:(.*)\blibarchive\b(.*?)(,.*)?$/,
              "Requires.private:\\1#{libarchive}/lib/pkgconfig/libarchive.pc\\3"
  end

  def caveats
    s = <<~EOS
      The global configuration directory is now #{pkgetc}/
      You may need to migrate any data in previous #{pkgetc}/mpv/
    EOS

    if OS.mac?
      s += <<~EOS

        A macOS application bundle was installed to:
          #{opt_prefix}/mpv.app
        Homebrew cannot write to /Applications itself; link it there with:
          ln -sfn #{opt_prefix}/mpv.app /Applications/mpv.app
        The symlink keeps pointing at the current version across upgrades.
      EOS
    end

    s
  end

  test do
    system bin/"mpv", "--ao=null", "--vo=null", test_fixtures("test.wav")
    assert_match "vapoursynth", shell_output("#{bin}/mpv --vf=help")

    # The `macos-bundle` target is built and installed above but was never
    # checked; a bundle missing its executable is otherwise silent.
    assert_path_exists prefix/"mpv.app/Contents/MacOS/mpv" if OS.mac?

    # Make sure `pkgconf` can parse `mpv.pc` after the `inreplace`.
    system "pkgconf", "--print-errors", "mpv"
  end
end
