shader_type spatial;
// Peça que pode ficar entre a câmera e o agente: com `cut` ligado, ela fura. Se nunca fura, use
// `solido_firme`: descartar pixel tira da placa de vídeo o atalho de pular o que está escondido.
#define CUTS
#include "solido.gdshaderinc"
