extends Node
# Caixa-preta do jogo — Claude (02/01/2027), ideia do David.
# Registra tudo o que acontece na partida com número, data, hora e tempo desde
# a abertura. Grava em arquivo (sobrevive a travamento) e mostra ao vivo numa
# página do celular ou PC que esteja no mesmo Wi-Fi.
# Só funciona em versão de teste (MODO_TESTE no main.gd). Não guarda nome,
# voz, imagem nem dado pessoal. Não envia nada para a internet.

const PORTA := 8081
const PASTA := "user://registros"
const MANTER := 10
const LOG_MOTOR := "user://logs/godot.log"
const MAX_ERROS_IGUAIS := 3

var sessao := ""
var linhas: PackedStringArray = PackedStringArray()
var contagem: Dictionary = {}
var arquivo: FileAccess = null
var texto_anterior := ""
var servidor: TCPServer = null
var clientes: Array = []
var inicio_ms := 0
var ultimo_quadro_ms := 0
var pior_quadro_ms := 0
var ultimo_tranco_ms := -10000
var espera_motor := 0.0
var lido_motor := 0
var erros_vistos: Dictionary = {}
var ultimo_erro := ""
var encerrado := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Conta a partir da inicialização do aplicativo, não daqui
	inicio_ms = 0
	ultimo_quadro_ms = Time.get_ticks_msec()
	sessao = Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	DirAccess.make_dir_recursive_absolute(PASTA)
	_ler_anterior()
	arquivo = FileAccess.open(PASTA + "/" + sessao + ".txt", FileAccess.WRITE)
	registrar("ABRIU", "sessão %s | aparelho %s | Godot %s | versão do jogo %s" % [sessao, OS.get_model_name(),
		str(Engine.get_version_info().get("string", "?")), str(ProjectSettings.get_setting("application/config/version", "?"))])
	if texto_anterior != "" and not ("| FECHOU #" in texto_anterior):
		registrar("AVISO", "a sessão anterior não fechou pelo SAIR: travou ou foi encerrada pelo sistema")
	servidor = TCPServer.new()
	if servidor.listen(PORTA) != OK:
		servidor = null
		registrar("AVISO", "a página do registro não abriu: porta %d ocupada" % PORTA)


func _ler_anterior() -> void:
	var nomes: Array = Array(DirAccess.get_files_at(PASTA))
	nomes.sort()
	if not nomes.is_empty():
		texto_anterior = FileAccess.get_file_as_string(PASTA + "/" + str(nomes[-1]))
	while nomes.size() >= MANTER:
		DirAccess.remove_absolute(PASTA + "/" + str(nomes.pop_front()))


func registrar(tipo: String, texto: String) -> void:
	# nº geral | data e hora | tempo desde abrir | tipo e nº do tipo | o que foi
	contagem[tipo] = int(contagem.get(tipo, 0)) + 1
	var ms := Time.get_ticks_msec() - inicio_ms
	var mili := int(fmod(Time.get_unix_time_from_system(), 1.0) * 1000.0)
	var linha := "%05d | %s.%03d | +%02d:%02d.%03d | %s #%d | %s" % [linhas.size() + 1,
		Time.get_datetime_string_from_system(false, true), mili, ms / 60000, (ms / 1000) % 60, ms % 1000,
		tipo, int(contagem[tipo]), texto.replace("\n", " / ").replace("\r", "")]
	linhas.append(linha)
	if arquivo:
		arquivo.store_line(linha)
		arquivo.flush()  # grava na hora: se travar, a linha já está salva


func endereco() -> String:
	if servidor == null:
		return ""
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return "http://" + ip + ":" + str(PORTA)
	return ""


func pior_quadro() -> int:
	# Quadro mais demorado desde a última pergunta, em milissegundos
	var valor := pior_quadro_ms
	pior_quadro_ms = 0
	return valor


func encerrar() -> void:
	if encerrado:
		return
	encerrado = true
	registrar("FECHOU", "jogo encerrado normalmente | total por tipo: " + str(contagem))


func _notification(o_que: int) -> void:
	match o_que:
		NOTIFICATION_WM_CLOSE_REQUEST:
			encerrar()
		NOTIFICATION_APPLICATION_PAUSED:
			registrar("SISTEMA", "jogo pausado pelo Quest (tirou o óculos ou abriu outro app)")
		NOTIFICATION_APPLICATION_RESUMED:
			registrar("SISTEMA", "jogo voltou")
			ultimo_quadro_ms = Time.get_ticks_msec()


func _process(delta: float) -> void:
	var agora := Time.get_ticks_msec()
	var demorou := agora - ultimo_quadro_ms
	ultimo_quadro_ms = agora
	pior_quadro_ms = maxi(pior_quadro_ms, demorou)
	if demorou > 250 and agora - ultimo_tranco_ms > 1000:
		ultimo_tranco_ms = agora
		registrar("TRANCO", "o jogo ficou %d ms sem atualizar" % demorou)
	espera_motor -= delta
	if espera_motor <= 0.0:
		espera_motor = 2.0
		_ler_erros_do_motor()
	_atender()


func _ler_erros_do_motor() -> void:
	# O Godot escreve os erros dele (inclusive de script, com a linha) neste
	# arquivo. Só lê o que é novo desde a última vez.
	var log_motor := FileAccess.open(LOG_MOTOR, FileAccess.READ)
	if log_motor == null:
		return
	if log_motor.get_length() <= lido_motor:
		return
	log_motor.seek(lido_motor)
	var bloco := log_motor.get_buffer(mini(log_motor.get_length() - lido_motor, 65536))
	lido_motor += bloco.size()
	for linha in bloco.get_string_from_utf8().split("\n", false):
		var limpa := linha.strip_edges()
		if "ERROR:" in limpa or "WARNING:" in limpa:
			ultimo_erro = limpa
			_registrar_erro(limpa)
		elif limpa.begins_with("at:") and ultimo_erro != "":
			_registrar_erro(ultimo_erro + " << " + limpa)
			ultimo_erro = ""


func _registrar_erro(texto: String) -> void:
	# Erro repetido todo quadro encheria o registro: mostra os primeiros e
	# depois só de 100 em 100, com a contagem.
	var vezes := int(erros_vistos.get(texto, 0)) + 1
	erros_vistos[texto] = vezes
	if vezes <= MAX_ERROS_IGUAIS or vezes % 100 == 0:
		registrar("ERRO", "(%dª vez) %s" % [vezes, texto])


# ------------------------------------------------------------ página no Wi-Fi
func _atender() -> void:
	if servidor == null:
		return
	while servidor.is_connection_available():
		var novo := servidor.take_connection()
		if novo and clientes.size() < 8:
			clientes.append({"peer": novo, "pedido": "", "envio": PackedByteArray(), "desde": Time.get_ticks_msec()})
	for c in clientes.duplicate():
		var peer: StreamPeerTCP = c["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED or Time.get_ticks_msec() - int(c["desde"]) > 15000:
			peer.disconnect_from_host()
			clientes.erase(c)
			continue
		var envio: PackedByteArray = c["envio"]
		if envio.is_empty():
			var disponivel := peer.get_available_bytes()
			if disponivel > 0:
				var lido: Array = peer.get_partial_data(mini(disponivel, 4096))
				c["pedido"] = str(c["pedido"]) + (lido[1] as PackedByteArray).get_string_from_utf8()
			if "\r\n\r\n" in str(c["pedido"]):
				c["envio"] = _resposta(str(c["pedido"]))
			continue
		# Manda em pedaços, sem nunca segurar o quadro do jogo
		var resultado: Array = peer.put_partial_data(envio.slice(0, 32768))
		if int(resultado[0]) != OK:
			peer.disconnect_from_host()
			clientes.erase(c)
			continue
		envio = envio.slice(int(resultado[1]))
		c["envio"] = envio
		if envio.is_empty():
			peer.disconnect_from_host()
			clientes.erase(c)


func _resposta(pedido: String) -> PackedByteArray:
	var partes := pedido.get_slice("\r\n", 0).split(" ")
	var caminho := partes[1] if partes.size() > 1 else "/"
	var tipo := "text/plain"
	var corpo := ""
	if caminho.begins_with("/dados"):
		# Primeira linha: sessão e total. Depois, as linhas a partir de "desde".
		var desde := 0
		if "desde=" in caminho:
			desde = clampi(int(caminho.get_slice("desde=", 1)), 0, linhas.size())
		corpo = sessao + "|" + str(linhas.size())
		for i in range(desde, mini(linhas.size(), desde + 400)):
			corpo += "\n" + linhas[i]
	elif caminho.begins_with("/anterior"):
		corpo = texto_anterior
	elif caminho == "/" or caminho.begins_with("/?"):
		tipo = "text/html"
		corpo = PAGINA
	else:
		return "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_utf8_buffer()
	var bytes := corpo.to_utf8_buffer()
	var cabecalho := "HTTP/1.1 200 OK\r\nContent-Type: " + tipo + "; charset=utf-8\r\nCache-Control: no-store\r\nConnection: close\r\nContent-Length: " + str(bytes.size()) + "\r\n\r\n"
	var tudo := cabecalho.to_utf8_buffer()
	tudo.append_array(bytes)
	return tudo


# A página guarda tudo no navegador: mesmo que o jogo trave ou o óculos durma,
# o que já chegou continua no celular.
const PAGINA := """<!DOCTYPE html>
<html lang='pt-BR'><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>
<title>Registro do teste</title>
<style>
body{margin:0;font-family:sans-serif;background:#10222e;color:#eaf6ff}
header{position:sticky;top:0;background:#16303f;padding:12px}
h1{font-size:18px;margin:0 0 6px}
#estado{font-size:15px;margin-bottom:10px}
button{font-size:16px;padding:12px 14px;border:0;border-radius:8px;background:#1e8e5a;color:#fff;margin:0 6px 6px 0}
button.b{background:#3b5566}
#linhas{font-family:monospace;font-size:12px;padding:8px}
#linhas div{padding:5px 0;border-bottom:1px solid #1d3a4a;overflow-wrap:anywhere}
.ERRO,.TRANCO,.AVISO{color:#ffb4a8}.MARCA{color:#ffe082}.ETAPA{color:#9fe8c0}
</style></head><body>
<header><h1>Registro do teste</h1><div id='estado'>Conectando ao jogo...</div>
<button id='baixar'>Baixar registro</button><button id='limpar' class='b'>Limpar</button></header>
<div id='linhas'></div>
<script>
var NL=String.fromCharCode(10), CHAVE='registro-itaplayse';
var guarda={ordem:[],texto:{}}, ocupado=false, falhas=0;
try{var g=JSON.parse(localStorage.getItem(CHAVE)); if(g&&g.ordem) guarda=g;}catch(e){}
function salvar(){try{localStorage.setItem(CHAVE,JSON.stringify(guarda));}catch(e){}}
function estado(t){document.getElementById('estado').textContent=t;}
function total(){var n=0; guarda.ordem.forEach(function(s){n+=guarda.texto[s].length;}); return n;}
function mostrar(linha){
  var d=document.createElement('div'), p=linha.split(' | ');
  d.textContent=linha; if(p[3]) d.className=p[3].split(' ')[0];
  var l=document.getElementById('linhas'); l.insertBefore(d,l.firstChild);
  while(l.childNodes.length>300) l.removeChild(l.lastChild);
}
function nova(s,inicio){ if(guarda.texto[s]) return; guarda.texto[s]=[]; if(inicio) guarda.ordem.unshift(s); else guarda.ordem.push(s); }
function pedir(caminho){
  var c=new AbortController(), t=setTimeout(function(){c.abort();},8000);
  return fetch(caminho,{cache:'no-store',signal:c.signal}).then(function(r){return r.text();}).finally(function(){clearTimeout(t);});
}
function ciclo(){
  if(ocupado) return; ocupado=true;
  var s=guarda.ordem[guarda.ordem.length-1], desde=s?guarda.texto[s].length:0;
  pedir('/dados?desde='+desde).then(function(t){
    var l=t.split(NL), c=l.shift().split('|'), id=c[0], n=parseInt(c[1],10);
    falhas=0;
    if(id!==s){ nova(id,false); salvar(); return true; }
    l.forEach(function(x){ if(x){guarda.texto[id].push(x); mostrar(x);} });
    if(l.length) salvar();
    estado('Recebendo ao vivo. '+total()+' linhas guardadas.');
    return guarda.texto[id].length<n;
  }).catch(function(){ falhas++; if(falhas>1) estado('Sem contato com o jogo. '+total()+' linhas guardadas aqui.'); return false; })
  .then(function(mais){ ocupado=false; if(mais) setTimeout(ciclo,50); });
}
function anterior(){
  return pedir('/anterior').then(function(t){
    if(!t) return; var l=t.split(NL).filter(Boolean), m=l[0].split('sessão ')[1]; if(!m) return;
    var id=m.split(' |')[0];
    if(!guarda.texto[id]) nova(id,true);
    if(guarda.texto[id].length<l.length) guarda.texto[id]=l;
    salvar();
  }).catch(function(){});
}
document.getElementById('baixar').onclick=function(){
  var t=guarda.ordem.map(function(s){return '===== SESSÃO '+s+' ====='+NL+guarda.texto[s].join(NL);}).join(NL+NL);
  var a=document.createElement('a'); a.href=URL.createObjectURL(new Blob([t],{type:'text/plain;charset=utf-8'}));
  a.download='registro-'+(guarda.ordem[guarda.ordem.length-1]||'vazio')+'.txt'; document.body.appendChild(a); a.click(); a.remove();
};
document.getElementById('limpar').onclick=function(){
  if(!confirm('Apagar as linhas guardadas neste aparelho?')) return;
  guarda={ordem:[],texto:{}}; salvar(); document.getElementById('linhas').textContent=''; estado('Limpo.');
};
guarda.ordem.forEach(function(s){guarda.texto[s].slice(-300).forEach(mostrar);});
anterior().then(function(){ciclo(); setInterval(ciclo,1500);});
</script></body></html>
"""
