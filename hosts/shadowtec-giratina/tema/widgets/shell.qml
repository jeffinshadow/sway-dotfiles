import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Mpris

// Widgets da área de trabalho: só desenham e só medem quando há monitor sem janelas (e fora do modo jogo).
ShellRoot {
  id: root
  readonly property string papel: "file://" + Quickshell.env("W_PAPEL") + "/"
  property bool jogo: false
  function janelas(tela) { return ToplevelManager.toplevels.values.filter(t => t.screens.some(s => s.name === tela.name)).length }
  readonly property bool algumLivre: Quickshell.screens.some(s => janelas(s) === 0)
  readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

  // Por máquina (widgets/maquina.env): arte e posição da logo nela; layout em pé só onde há arte pra ele
  readonly property var arte: (Quickshell.env("W_ARTE") ?? "2560 1440").split(" ").map(Number)
  readonly property var logo: (Quickshell.env("W_LOGO") ?? "0 0").split(" ").map(Number)
  readonly property int passo: Number(Quickshell.env("W_PASSO") ?? 2000)
  readonly property bool temRetrato: Quickshell.env("W_RETRATO") === "1"
  readonly property bool temGpu: !!(Quickshell.env("W_GPU") || Quickshell.env("W_RC6"))

  component Ic: Text { font.family: "Symbols Nerd Font"; font.pixelSize: 18; color: Tema.claro }
  component Tx: Text { font.family: "Google Sans"; font.pixelSize: 16; color: Tema.texto }
  component Num: Text { font.family: "Google Sans Display"; font.pixelSize: 20; font.weight: Font.Bold; color: Tema.texto }
  component Vidro: Rectangle { color: "#8C0E0E12"; border { width: 1; color: "#1AFFFFFF" } radius: Tema.raio }

  SystemClock { id: relogio; precision: SystemClock.Hours }

  // ---------- medições ----------
  property var hCpu: Array(30).fill(0)
  property var hGpu: Array(30).fill(0)
  property int tCpu: 0
  property int tGpu: 0
  property real mem: 0
  property real disco: 0
  property real jogos: -1
  property var ant: [0, 0]
  property var antRc6: [0, 0]
  component Arq: FileView { blockLoading: true; printErrors: false }
  Arq { id: fStat; path: "/proc/stat" }
  Arq { id: fMem; path: "/proc/meminfo" }
  Arq { id: fGpu; path: Quickshell.env("W_GPU") ?? "" }
  Arq { id: fRc6; path: Quickshell.env("W_RC6") ?? "" }
  Arq { id: fTc; path: Quickshell.env("W_CPU_T") ?? "" }
  Arq { id: fTg; path: Quickshell.env("W_GPU_T") ?? "" }
  Process { id: existeJogo; command: ["test", "-e", Quickshell.env("W_JOGO")]; onExited: c => root.jogo = c === 0 }
  Timer { interval: 4000; running: true; repeat: true; triggeredOnStart: true; onTriggered: existeJogo.running = true }
  Timer { interval: root.passo; repeat: true; triggeredOnStart: true; running: root.algumLivre && !root.jogo
    onTriggered: {
      for (const f of [fStat, fMem, fGpu, fRc6, fTc, fTg]) f.reload()
      const v = fStat.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number), t = v.reduce((a, b) => a + b), i = v[3] + v[4]
      const u = root.ant[0] && t > root.ant[0] ? 100 * (1 - (i - root.ant[1]) / (t - root.ant[0])) : 0
      root.ant = [t, i]
      root.hCpu = root.hCpu.slice(1).concat([Math.max(0, u)]); root.hGpu = root.hGpu.slice(1).concat([fRc6.path != "" ? root.usoRc6() : Number(fGpu.text()) || 0])
      root.tCpu = Number(fTc.text()) / 1000; root.tGpu = Number(fTg.text()) / 1000
      const m = k => Number(fMem.text().match(new RegExp(k + ":\\s+(\\d+)"))[1]); root.mem = 1 - m("MemAvailable") / m("MemTotal")
    } }
  function usoRc6() { // Intel: o que não foi repouso foi uso
    const a = Date.now(), r = Number(fRc6.text()), [a0, r0] = root.antRc6
    if (!(r > 0) || r < r0) return root.hGpu[29]; root.antRc6 = [a, r]   // leitura falhou: repete o último
    return a0 ? Math.max(0, Math.min(100, 100 * (1 - (r - r0) / (a - a0)))) : 0 }
  Process { id: df; command: ["df", "--output=pcent", "/"].concat(Quickshell.env("W_JOGOS") ? [Quickshell.env("W_JOGOS")] : [])
    stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n").slice(1).map(x => parseInt(x) / 100); root.disco = l[0]; root.jogos = l.length > 1 ? l[1] : -1 } } }
  Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: root.algumLivre && !root.jogo; onTriggered: df.running = true }

  // ---------- peças ----------
  component Grafico: Shape { id: g; property var dados; width: 150; height: 28; preferredRendererType: Shape.CurveRenderer
    readonly property var pts: dados.map((v, i) => Qt.point(2 + i * (width - 4) / (dados.length - 1), height - 2 - Math.min(100, v) * (height - 4) / 100))
    ShapePath { strokeWidth: -1; fillColor: Qt.alpha(Tema.p, .16); PathPolyline { path: g.pts.concat([Qt.point(g.width - 2, g.height), Qt.point(2, g.height), g.pts[0]]) } }
    ShapePath { strokeWidth: 2; strokeColor: Tema.p; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap; PathPolyline { path: g.pts } }
    Rectangle { width: 6; height: 6; radius: 3; color: Tema.claro; x: g.width - 5; y: g.pts[g.pts.length - 1].y - 3 } }
  component Linha: Item { id: li; property string icone; property string nome; property var dados; property int grau; width: 378; height: 38
    Ic { text: li.icone; width: 22; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
    Tx { id: no; x: 34; text: li.nome; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
    Grafico { x: 104; dados: li.dados; anchors.verticalCenter: parent.verticalCenter }
    Num { id: nu; anchors { right: pc.left; baseline: no.baseline } text: Math.round(li.dados[li.dados.length - 1]) }
    Tx { id: pc; anchors { right: parent.right; rightMargin: 54; baseline: no.baseline } text: "%"; font.pixelSize: 14; color: Tema.texto3; leftPadding: 1 }
    Tx { anchors { right: parent.right; baseline: no.baseline } visible: li.grau > 0; text: li.grau + " °C"; font.pixelSize: 14; color: Tema.texto3 } }
  component Medidor: Item { id: me; property string nome; property real frac; property int cheio: 101; height: 33
    Tx { text: me.nome; font.pixelSize: 14 } Tx { anchors.right: parent.right; text: Math.round(me.frac * 100) + "%"; font.pixelSize: 14; color: me.frac * 100 >= me.cheio ? "#F2DA66" : Tema.texto3 }
    Rectangle { y: 25; width: parent.width; height: 6; radius: 3; color: Tema.trilho; Rectangle { height: 6; radius: 3; width: Math.max(6, parent.width * me.frac); color: me.frac * 100 >= me.cheio ? "#F2DA66" : Tema.p } } }
  component Resumo: Row { id: re; property string nome; property int valor; property string extra; spacing: 8
    Tx { id: rn; text: re.nome; color: Tema.texto2 }
    Num { anchors.baseline: rn.baseline; text: re.valor; font.pixelSize: 18 } Tx { anchors.baseline: rn.baseline; text: "%"; font.pixelSize: 14; color: Tema.texto3; leftPadding: -6 }
    Tx { anchors.baseline: rn.baseline; visible: text !== ""; text: re.extra; font.pixelSize: 14; color: Tema.texto3 } }

  // Com janela aberta o papel de parede aparece desfocado: imagem pronta (Tema.desfoque), a GPU não desfoca nada.
  // A camada fica sempre de pé e só a imagem liga e desliga, pra troca ser imediata.
  Variants { model: Quickshell.screens
    PanelWindow { id: pd; required property var modelData; screen: modelData
      readonly property string arq: (root.temRetrato && modelData.width < modelData.height ? Tema.desfoqueRetrato : Tema.desfoque) ?? ""
      visible: arq !== ""
      anchors { top: true; bottom: true; left: true; right: true } exclusionMode: ExclusionMode.Ignore; color: "transparent"
      mask: Region {}
      WlrLayershell.namespace: "giratina-fundo"; WlrLayershell.layer: WlrLayer.Bottom
      Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; smooth: true; source: pd.arq ? root.papel + pd.arq : ""
        visible: root.janelas(pd.modelData) > 0 && !root.jogo } } }

  // Arte (logo do 32", dia e Giratina do monitor em pé) numa camada sem vidro: o blur do SwayFX pega também
  // a borda semitransparente das imagens e desenhava um contorno cinza em volta da Giratina.
  Variants { model: Quickshell.screens
    PanelWindow { id: w; required property var modelData; screen: modelData
      readonly property bool larga: !root.temRetrato || modelData.width >= modelData.height
      readonly property bool livre: root.janelas(modelData) === 0 && !root.jogo
      visible: livre || fundo.opacity > 0
      anchors { top: true; bottom: true; left: true; right: true } exclusionMode: ExclusionMode.Ignore; color: "transparent"
      mask: Region {}
      WlrLayershell.namespace: "giratina-arte"; WlrLayershell.layer: WlrLayer.Bottom
      Item { id: fundo; anchors.fill: parent; opacity: w.livre ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Tema.transicao; easing.type: Easing.OutCubic } }
        Image { readonly property real k: Math.max(w.width / root.arte[0], w.height / root.arte[1]) // mesmo corte do "fill" do papel de parede
          visible: w.larga; x: (w.width - root.arte[0] * k) / 2 + root.logo[0] * k; y: (w.height - root.arte[1] * k) / 2 + root.logo[1] * k
          width: implicitWidth * k; height: implicitHeight * k; smooth: true; mipmap: k < 1; source: root.papel + "logo-recorte.png" }
        Item { visible: !w.larga; anchors.fill: parent
          Tx { anchors.horizontalCenter: parent.horizontalCenter; y: 176; font { pixelSize: 28; weight: Font.Medium } color: Tema.texto2; text: relogio.date.toLocaleString(Qt.locale("pt_BR"), "dddd · MMMM") }
          Text { id: dia; visible: false; layer.enabled: true; width: w.width; height: 900; y: 60; horizontalAlignment: Text.AlignHCenter; text: relogio.date.getDate(); font { family: "Google Sans Display"; weight: Font.Bold; pixelSize: 760; letterSpacing: -34 } rightPadding: 0; color: "white"; renderType: Text.CurveRendering }
          Rectangle { id: degrade; visible: false; layer.enabled: true; width: w.width; height: 900
            gradient: Gradient { GradientStop { position: .22; color: "#D23A4C" } GradientStop { position: .50; color: "#86283A" } GradientStop { position: .68; color: "#8C4A1822" } GradientStop { position: .80; color: "#004A1822" } } }
          MultiEffect { x: 0; y: dia.y; width: w.width; height: 900; source: degrade; maskEnabled: true; maskSource: dia; maskThresholdMin: .5; maskSpreadAtMin: 1 }
          Image { anchors.fill: parent; source: root.temRetrato ? root.papel + "giratina-retrato-recorte.png" : "" }
        } } } }

  Variants { model: Quickshell.screens
    PanelWindow { id: w; required property var modelData; screen: modelData
      readonly property bool larga: !root.temRetrato || modelData.width >= modelData.height
      readonly property bool livre: root.janelas(modelData) === 0 && !root.jogo
      visible: livre || cena.opacity > 0
      anchors { top: true; bottom: true; left: true; right: true } exclusionMode: ExclusionMode.Ignore; color: "transparent"
      mask: Region { item: larga ? null : tocar }
      WlrLayershell.namespace: "giratina-widgets"; WlrLayershell.layer: WlrLayer.Bottom
      Item { id: cena; anchors.fill: parent; opacity: w.livre ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Tema.transicao; easing.type: Easing.OutCubic } }

        // ----- 32": ilha -----
        Vidro { visible: w.larga; scale: Tema.escala; transformOrigin: Item.Bottom; width: 420; height: root.temGpu ? 154 : 116; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
          Column { x: 21; y: 14
            Linha { icone: "󰘚"; nome: "CPU"; dados: root.hCpu; grau: root.tCpu }
            Linha { visible: root.temGpu; icone: "󰢮"; nome: "GPU"; dados: root.hGpu; grau: root.tGpu }
            Item { width: 1; height: 10 }
            Row { spacing: 18; readonly property int n: root.jogos >= 0 ? 3 : 2; readonly property real l: (378 - 18 * (n - 1)) / n
              Medidor { width: parent.l; nome: "Memória"; frac: root.mem; cheio: 90 } Medidor { width: parent.l; nome: "Disco"; frac: root.disco; cheio: 85 }
              Medidor { visible: root.jogos >= 0; width: parent.l; nome: "Jogos"; frac: Math.max(0, root.jogos); cheio: 90 } } } }

        // ----- monitor em pé: música e resumo -----
        Item { visible: !w.larga; anchors.fill: parent
          Vidro { id: cartao; readonly property bool som: root.player !== null; x: 274; width: 532; height: som ? 182 : 62; anchors { bottom: parent.bottom; bottomMargin: 24 }
            Item { visible: cartao.som; anchors.fill: parent
              ClippingRectangle { x: 20; y: 20; width: 84; height: 84; radius: Tema.raio * .8; color: "#4E1620"
                Ic { anchors.centerIn: parent; text: "󰝚"; font.pixelSize: 36 } Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize.width: 168; source: root.player?.trackArtUrl ?? "" } }
              Tx { x: 122; y: 24; width: 310; elide: Text.ElideRight; text: root.player?.trackTitle || "Sem título"; font { pixelSize: 18; weight: Font.Medium } }
              Tx { x: 122; y: 47; width: 310; elide: Text.ElideRight; text: root.player?.trackArtist ?? ""; font.pixelSize: 14; color: Tema.texto2 }
              Item { id: prog; x: 122; y: 78; width: 313; height: 20; property real frac: 0; readonly property real l: Math.max(8, (width - 14) * frac)
                Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: w.livre && (root.player?.isPlaying ?? false); onTriggered: { const p = root.player; prog.frac = p && p.length > 0 ? Math.min(1, p.position / p.length) : 0 } }
                Shape { width: parent.width; height: 20; preferredRendererType: Shape.CurveRenderer
                  ShapePath { strokeWidth: 3; strokeColor: Tema.p; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathPolyline { path: Array.from({length: Math.max(2, Math.floor(prog.l / 2))}, (_, i) => Qt.point(2 + i * 2, 10 - 3.4 * Math.sin(i * 2 / 41 * 2 * Math.PI))) } } }
                Rectangle { x: prog.l + 4; width: 3; height: 20; radius: 2; color: Tema.texto } Rectangle { x: prog.l + 12; y: 9; width: Math.max(0, prog.width - x); height: 3; radius: 2; color: Tema.trilho } }
              Rectangle { id: tocar; x: 455; y: 34; width: 56; height: 56; radius: Tema.raio * .8; color: area.containsMouse ? Qt.lighter(Tema.p, 1.12) : Tema.p
                Ic { anchors.centerIn: parent; text: root.player?.isPlaying ? "󰏤" : "󰐊"; font.pixelSize: 24; color: Tema.sobre } MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.player?.togglePlaying() } }
              Rectangle { x: 20; y: 122; width: 492; height: 1; color: "#14FFFFFF" } }
            Item { x: 20; width: 492; height: 24; anchors { bottom: parent.bottom; bottomMargin: 18 }
              Resumo { nome: "CPU"; valor: root.hCpu[29]; extra: root.tCpu + " °C" } Resumo { anchors.horizontalCenter: parent.horizontalCenter; nome: "GPU"; valor: root.hGpu[29]; extra: root.tGpu + " °C" } Resumo { anchors.right: parent.right; nome: "Memória"; valor: root.mem * 100 } } } }
      } } }
}
