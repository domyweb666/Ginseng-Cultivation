import AVFoundation
import SwiftUI
import UIKit

/// 境界碑上會動的立繪：一支剛好一輪的影片循環播（2026-12-10 換成人蔘精，原本是像素格子圖）。
/// 用 AVQueuePlayer 加 AVPlayerLooper：它先把下一輪排好，接縫不會閃黑。
/// 只放影像、靜音，也不碰 AVAudioSession：碰了會打斷使用者正在聽的音樂。
/// 播不播由境界碑決定，isPlaying 是 false 就停在當格（被表單、慶祝蓋住或切到別頁時）。
/// 從畫面拿掉時整個停掉、放掉影片（減少動態效果、低耗電、app 不在前景時境界碑改放靜態圖）。
struct PortraitVideoView: UIViewRepresentable {
    let url: URL
    let isPlaying: Bool

    func makeUIView(context: Context) -> PortraitVideoPlayerView {
        let view = PortraitVideoPlayerView()
        view.setUp()
        view.load(url)
        view.setPlaying(isPlaying)
        return view
    }

    func updateUIView(_ uiView: PortraitVideoPlayerView, context: Context) {
        uiView.load(url)
        uiView.setPlaying(isPlaying)
    }

    static func dismantleUIView(_ uiView: PortraitVideoPlayerView, coordinator: ()) {
        uiView.stop()
    }
}

/// 背後真正的 UIView：放一層 AVPlayerLayer，大小跟著 SwiftUI 給的框走。
/// 底是透明的：影片第一格還沒解出來時，露出底下同一格的靜態圖，不會先閃一塊空白。
final class PortraitVideoPlayerView: UIView {
    private let player = AVQueuePlayer()
    private let playerLayer = AVPlayerLayer()
    /// 循環靠它；放掉就不再循環，所以要一直留著，換影片時換一個新的。
    private var looper: AVPlayerLooper?
    /// 現在載的是哪一支。境界碑每次重畫都會叫 load，同一支就不重載，免得每次都從頭播。
    private var loadedURL: URL?

    /// 播放速度：2026-12-12 多米說動得太快，原速的 0.6 倍（2 秒那支變 3.3 秒一輪）。
    /// 用 defaultRate：play() 都照這個速度播，暫停再播也不會回到原速。
    static let playbackRate: Float = 0.6

    /// 只在建立時叫一次（makeUIView）。
    func setUp() {
        player.isMuted = true
        player.defaultRate = Self.playbackRate
        // 立繪不是在看的影片，播著也照系統設定讓螢幕自動變暗、鎖定。
        player.preventsDisplaySleepDuringVideoPlayback = false
        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
        layer.addSublayer(playerLayer)
        backgroundColor = .clear
        isUserInteractionEnabled = false
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // 關掉圖層的隱含動畫：不然框一變，影片會從舊的大小滑過去。
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = bounds
        CATransaction.commit()
    }

    func load(_ url: URL) {
        guard url != loadedURL else { return }
        loadedURL = url
        looper?.disableLooping()
        player.removeAllItems()
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
    }

    func setPlaying(_ isPlaying: Bool) {
        if isPlaying {
            player.play()
        } else {
            player.pause()
        }
    }

    func stop() {
        player.pause()
        looper?.disableLooping()
        looper = nil
        player.removeAllItems()
        loadedURL = nil
    }
}
