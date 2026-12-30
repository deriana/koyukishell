import QtQuick
import QtMultimedia

VideoOutput {
    id: root

    property string file: ""
    property bool playing: true
    property bool shown: false

    function follow(): void {
        if (playing)
            player.play();
        else
            player.pause();
    }

    fillMode: VideoOutput.PreserveAspectCrop
    onPlayingChanged: follow()
    onFileChanged: {
        shown = false;
        player.source = file;
        follow();
    }

    MediaPlayer {
        id: player

        videoOutput: root // and no audio output, so it is silent
        loops: MediaPlayer.Infinite
        onErrorOccurred: (error, text) => {
            root.shown = false;
            console.warn("Moving wallpaper:", text);
        }
        onPositionChanged: if (player.position > 0 && player.hasVideo)
            root.shown = true
    }
}
