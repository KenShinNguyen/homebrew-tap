class Libass < Formula
  desc "Subtitle renderer for the ASS/SSA subtitle format"
  homepage "https://github.com/libass/libass"
  url "https://github.com/libass/libass/releases/download/0.17.5/libass-0.17.5.tar.xz"
  sha256 "2dca25c0e0c837ddf00b52011b3f82cac1e4ddd3ad018227806b0c2288864acc"
  license "ISC"
  compatibility_version 1

  livecheck do
    url :stable
    strategy :github_latest
  end

  head do
    url "https://github.com/libass/libass.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  depends_on "pkgconf" => :build
  depends_on "freetype"
  depends_on "fribidi"
  depends_on "harfbuzz"
  depends_on "libunibreak"

  on_macos do
    depends_on "fontconfig" => :optional
  end

  on_linux do
    depends_on "fontconfig"
  end

  on_intel do
    depends_on "nasm" => :build
  end

  deny_network_access!

  def install
    # Tune for the machine doing the build; this tap never ships bottles.
    optflags = Hardware::CPU.arm? ? "-mcpu=native" : "-march=native -mtune=native"
    # `-Ofast` implies `-ffast-math`, which breaks the IEEE semantics the
    # rasteriser relies on. Set HOMEBREW_TAP_FAST_MATH=1 to opt back in.
    optflags += ENV["HOMEBREW_TAP_FAST_MATH"] ? " -Ofast" : " -O3"
    optflags += " -flto"
    ENV.append "CFLAGS", optflags
    # Autotools links with $(CC) $(CFLAGS) $(LDFLAGS); LTO needs the flag at
    # link time too, and relying on CFLAGS reaching the link line is fragile.
    ENV.append "LDFLAGS", optflags

    # libass uses coretext on macOS, fontconfig on Linux. This has to be an
    # array: `args` is splatted into `system` below, and a bare string would be
    # concatenated with the next flag into a single bogus argument.
    args = (OS.mac? && build.without?("fontconfig")) ? ["--disable-fontconfig"] : []
    args << "--enable-large-tiles"
    # Fail loudly rather than quietly building without the system font provider.
    args << "--enable-coretext" if OS.mac?
    args << "--enable-libunibreak"

    system "autoreconf", "--force", "--install", "--verbose" if build.head?
    system "./configure", *args, *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include "ass/ass.h"
      int main() {
        ASS_Library *library;
        ASS_Renderer *renderer;
        library = ass_library_init();
        if (library) {
          renderer = ass_renderer_init(library);
          if (renderer) {
            ass_renderer_done(renderer);
            ass_library_done(library);
            return 0;
          }
          else {
            ass_library_done(library);
            return 1;
          }
        }
        else {
          return 1;
        }
      }
    CPP
    system ENV.cc, "test.cpp", "-I#{include}", "-L#{lib}", "-lass", "-o", "test"
    system "./test"
  end
end
