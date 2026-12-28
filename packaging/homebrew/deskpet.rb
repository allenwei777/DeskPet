cask "deskpet" do
  version "0.9.0"
  sha256 "05beb89d556af695a0c1aaa8e9409cd61f6d6f5f7ae3b44ac2935dd92bce77f3"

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
