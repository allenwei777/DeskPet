cask "deskpet" do
  version "0.9.1"
  sha256 "6e2d3a48ca54c63902267c970261468719283355330101e4c5076b53423bebd1"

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
