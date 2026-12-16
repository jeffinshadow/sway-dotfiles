pragma Singleton
import QtQuick
QtObject { // cor por máquina: este arquivo é próprio de cada uma
  readonly property int raio: 12 // cantos da ilha e cartões: igual ao corner_radius do fx-1.conf
  readonly property real escala: 1
  readonly property int transicao: 0 // ms do sumiço com janela aberta
  // Papel de parede já desfocado, no lugar do nítido enquanto houver janela (em papel/; vazio = não troca)
  readonly property string desfoque: "giratina-desfocado.png"
  readonly property string desfoqueRetrato: "giratina-retrato-desfocado.png"
  readonly property color p: "#D63B4D"
  readonly property color claro: "#FF8F97"
  readonly property color sobre: "#FFFFFF"
  readonly property color trilho: "#2BFF8F97"
  readonly property color texto: "#F0EDEE"
  readonly property color texto2: "#C6C4C6"
  readonly property color texto3: "#B4B2B5"
}
