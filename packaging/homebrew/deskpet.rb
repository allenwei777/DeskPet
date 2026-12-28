cask "deskpet" do
  version "0.8.0"
  sha256 "1a0a252cee09ab2e2b0adac0c4677c21699ab5cb67469f22f6f7847ff398c87c"

  url "https://github.com/allenwei777/DeskPet/releases/download/v#{version}/DeskPet.dmg"
  name "DeskPet"
  desc "Private native macOS desktop pet with moods, walks, focus timers, and custom GIF pets"
  homepage "https://allenwei777.github.io/DeskPet/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :ventura"

  app "DeskPet.app"
end
