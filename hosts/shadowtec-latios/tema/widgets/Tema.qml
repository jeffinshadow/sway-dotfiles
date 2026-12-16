pragma Singleton
import QtQuick
QtObject { // cor por máquina: este arquivo é próprio de cada uma
  readonly property int raio: 20 // cantos da ilha e cartões: igual ao corner_radius do fx-1.conf
  readonly property real escala: 1.15 // 12,5" a 176 PPI: a ilha um pouco maior
  readonly property int transicao: 0 // ms do sumiço com janela aberta; a HD 620 engasga
  // Papel de parede já desfocado, no lugar do nítido enquanto houver janela (em papel/; vazio = não troca)
  readonly property string desfoque: "latios-desfocado.png"
  readonly property string desfoqueRetrato: ""
  readonly property color p: "#5294E2"
  readonly property color claro: "#8AB8F0"
  readonly property color sobre: "#0B0D10"
  readonly property color trilho: "#2B8AB8F0"
  readonly property color texto: "#F0EDEE"
  readonly property color texto2: "#C6C4C6"
  readonly property color texto3: "#B4B2B5"
}
