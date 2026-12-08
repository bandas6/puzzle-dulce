extends Node
## Monetización: AdMob (anuncios) + Google Play Billing (compra "quitar anuncios").
##
## En Android, con los plugins activos, todo es REAL. En la PC (o si falta un
## plugin) se usa una simulación, para poder probar el juego sin teléfono.

signal remove_ads_changed
signal price_changed(text: String)
signal notice(text: String)

var busy := false
var ads_native := false
var billing_native := false
var remove_ads_price := AdsConfig.REMOVE_ADS_FALLBACK_PRICE
var privacy_options_required := false

var _ads_ready := false
var _rewarded: RewardedAd
var _interstitial: InterstitialAd
var _loading := {"rewarded": false, "interstitial": false}
var _retries := {"rewarded": 0, "interstitial": 0}
var _billing: BillingClient
var _purchase_cb := Callable()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ads_native = Engine.has_singleton("PoingGodotAdMob")
	billing_native = Engine.has_singleton("GodotGooglePlayBilling")
	print("[monetización] anuncios: ", "AdMob" if ads_native else "simulados",
		" · compras: ", "Google Play" if billing_native else "simuladas")
	if ads_native:
		_request_consent()
	if billing_native:
		_setup_billing()


# ---------------------------------------------------------------- Consentimiento + AdMob

## Consentimiento (GDPR/UMP) primero; después se inicializa AdMob.
func _request_consent() -> void:
	var params := ConsentRequestParameters.new()
	var info := UserMessagingPlatform.consent_information
	info.update(params, func():
		privacy_options_required = info.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED
		if info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED and info.get_is_consent_form_available():
			UserMessagingPlatform.load_consent_form(
				func(form: ConsentForm): form.show(func(_e): _init_ads()),
				func(_e: FormError): _init_ads())
		else:
			_init_ads()
	, func(e: FormError):
		push_warning("UMP: " + str(e.message if e else ""))
		_init_ads())


## Botón "Privacidad de anuncios": obligatorio cuando Google lo indica (usuarios de la UE/Reino Unido).
func show_privacy_options() -> void:
	if ads_native:
		UserMessagingPlatform.show_privacy_options_form(func(_e): pass)


func _init_ads() -> void:
	if _ads_ready:
		return
	_ads_ready = true
	var conf := RequestConfiguration.new()
	conf.max_ad_content_rating = AdsConfig.MAX_AD_RATING
	MobileAds.set_request_configuration(conf)
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status):
		_load_rewarded()
		_load_interstitial()
	MobileAds.initialize(listener)


func _retry_later(kind: String, fn: Callable) -> void:
	_retries[kind] += 1
	var wait := minf(64.0, pow(2.0, _retries[kind]) * 2.0)
	get_tree().create_timer(wait).timeout.connect(fn)


func _load_rewarded() -> void:
	if not _ads_ready or _loading.rewarded or _rewarded != null:
		return
	_loading.rewarded = true
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd):
		_loading.rewarded = false
		_retries.rewarded = 0
		_rewarded = ad
	cb.on_ad_failed_to_load = func(err: LoadAdError):
		_loading.rewarded = false
		push_warning("AdMob recompensado no cargó: " + err.message)
		_retry_later("rewarded", _load_rewarded)
	RewardedAdLoader.new().load(AdsConfig.rewarded_id(), AdRequest.new(), cb)


func _load_interstitial() -> void:
	if not _ads_ready or Save.data.no_ads or _loading.interstitial or _interstitial != null:
		return
	_loading.interstitial = true
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd):
		_loading.interstitial = false
		_retries.interstitial = 0
		_interstitial = ad
	cb.on_ad_failed_to_load = func(err: LoadAdError):
		_loading.interstitial = false
		push_warning("AdMob intersticial no cargó: " + err.message)
		_retry_later("interstitial", _load_interstitial)
	InterstitialAdLoader.new().load(AdsConfig.interstitial_id(), AdRequest.new(), cb)


func rewarded_ready() -> bool:
	return not ads_native or _rewarded != null


# ---------------------------------------------------------------- Anuncios

## Anuncio recompensado: el jugador elige verlo. on_reward solo se llama si AdMob confirma la recompensa.
func show_rewarded(on_reward: Callable, on_unavailable: Callable = Callable()) -> void:
	if not ads_native:
		_count_ad("recompensado")
		await _fake_ad("Anuncio recompensado")
		on_reward.call()
		return
	if _rewarded == null:
		_load_rewarded()
		notice.emit("No hay anuncios disponibles ahora. Prueba en unos segundos.")
		if on_unavailable.is_valid():
			on_unavailable.call()
		return
	busy = true
	var ad := _rewarded
	_rewarded = null
	var state := {"earned": false, "closed": false, "done": false}
	var finish := func():
		if state.done:
			return
		state.done = true
		busy = false
		ad.destroy()
		_load_rewarded()
		if state.earned:
			_count_ad("recompensado")
			on_reward.call()
		elif on_unavailable.is_valid():
			on_unavailable.call()
	var fs := FullScreenContentCallback.new()
	fs.on_ad_dismissed_full_screen_content = func():
		state.closed = true
		# La recompensa puede llegar justo después del cierre: esperamos un instante.
		get_tree().create_timer(0.4).timeout.connect(finish)
	fs.on_ad_failed_to_show_full_screen_content = func(err: AdError):
		notice.emit("No se pudo mostrar el anuncio.")
		push_warning("AdMob: " + err.message)
		finish.call()
	ad.full_screen_content_callback = fs
	var reward := OnUserEarnedRewardListener.new()
	reward.on_user_earned_reward = func(_item: RewardedItem):
		state.earned = true
		if state.closed:
			finish.call()
	ad.show(reward)


## Anuncio entre partidas: cada 2 partidas terminadas, salvo que se haya comprado "quitar anuncios".
func maybe_interstitial(done: Callable) -> void:
	if Save.data.no_ads or int(Save.data.plays) % 2 != 0:
		done.call()
		return
	if not ads_native:
		_count_ad("entre partidas")
		await _fake_ad("Anuncio entre partidas")
		done.call()
		return
	if _interstitial == null:
		_load_interstitial()
		done.call()
		return
	busy = true
	var ad := _interstitial
	_interstitial = null
	var close := func():
		busy = false
		ad.destroy()
		_load_interstitial()
		done.call()
	var fs := FullScreenContentCallback.new()
	fs.on_ad_dismissed_full_screen_content = close
	fs.on_ad_failed_to_show_full_screen_content = func(_err: AdError): close.call()
	ad.full_screen_content_callback = fs
	_count_ad("entre partidas")
	ad.show()


func _count_ad(kind: String) -> void:
	Save.data.ads = int(Save.data.ads) + 1
	Save.log_event("anuncio", kind)


# ---------------------------------------------------------------- Google Play Billing

func _setup_billing() -> void:
	_billing = BillingClient.new()
	add_child(_billing)
	_billing.connected.connect(_on_billing_connected)
	_billing.disconnected.connect(func(): get_tree().create_timer(15.0).timeout.connect(_billing.start_connection))
	_billing.connect_error.connect(func(code: int, msg: String):
		push_warning("Billing no conectó (%d): %s" % [code, msg])
		get_tree().create_timer(30.0).timeout.connect(_billing.start_connection))
	_billing.query_product_details_response.connect(_on_product_details)
	_billing.query_purchases_response.connect(_on_purchases_query)
	_billing.on_purchase_updated.connect(_on_purchase_updated)
	_billing.acknowledge_purchase_response.connect(func(r: Dictionary):
		if int(r.response_code) != BillingClient.BillingResponseCode.OK:
			push_warning("No se pudo reconocer la compra: " + str(r.get("debug_message", ""))))
	_billing.start_connection()


func _on_billing_connected() -> void:
	_billing.query_product_details(PackedStringArray([AdsConfig.REMOVE_ADS_ID]), BillingClient.ProductType.INAPP)
	_billing.query_purchases(BillingClient.ProductType.INAPP)


func _on_product_details(r: Dictionary) -> void:
	if int(r.response_code) != BillingClient.BillingResponseCode.OK:
		push_warning("Detalles de producto: " + str(r.get("debug_message", "")))
		return
	for d in r.get("product_details", []):
		if d.product_id == AdsConfig.REMOVE_ADS_ID:
			var offers = d.get("one_time_purchase_offer_details_list")
			if offers != null and offers.size() > 0:
				remove_ads_price = offers[0].formatted_price
				price_changed.emit(remove_ads_price)


## Al abrir el juego: Google Play es la fuente de verdad (restaura compras y retira las reembolsadas).
func _on_purchases_query(r: Dictionary) -> void:
	if int(r.response_code) != BillingClient.BillingResponseCode.OK:
		return
	var owned := false
	for p in r.get("purchases", []):
		if _handle_purchase(p):
			owned = true
	if owned != bool(Save.data.no_ads):
		Save.data.no_ads = owned
		Save.save()
		remove_ads_changed.emit()


func _on_purchase_updated(r: Dictionary) -> void:
	var code := int(r.response_code)
	var ok := false
	if code == BillingClient.BillingResponseCode.OK:
		for p in r.get("purchases", []):
			if _handle_purchase(p):
				ok = true
	elif code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED:
		_grant_remove_ads()
		ok = true
		_billing.query_purchases(BillingClient.ProductType.INAPP)
	elif code != BillingClient.BillingResponseCode.USER_CANCELED:
		notice.emit("No se pudo completar la compra (código %d)." % code)
	_finish_purchase(ok)


func _handle_purchase(p: Dictionary) -> bool:
	if not AdsConfig.REMOVE_ADS_ID in p.get("product_ids", []):
		return false
	var st := int(p.get("purchase_state", 0))
	if st == BillingClient.PurchaseState.PURCHASED:
		# Reconocer la compra: si no se hace en 3 días, Google la reembolsa.
		if not p.get("is_acknowledged", false):
			_billing.acknowledge_purchase(p.purchase_token)
		_grant_remove_ads()
		return true
	if st == BillingClient.PurchaseState.PENDING:
		notice.emit("Tu pago está pendiente. Los anuncios se quitarán cuando se confirme.")
	return false


func _grant_remove_ads() -> void:
	if not Save.data.no_ads:
		Save.data.no_ads = true
		Save.log_event("compra", "quitar_anuncios")
		Save.save()
		_interstitial = null
		remove_ads_changed.emit()


func _finish_purchase(ok: bool) -> void:
	busy = false
	if _purchase_cb.is_valid():
		var cb := _purchase_cb
		_purchase_cb = Callable()
		cb.call(ok)


## Compra única para quitar los anuncios entre niveles.
func buy_remove_ads(done: Callable) -> void:
	if billing_native:
		if not _billing.is_ready():
			notice.emit("Google Play no está disponible. Revisa tu conexión.")
			_billing.start_connection()
			done.call(false)
			return
		_purchase_cb = done
		busy = true
		var r := _billing.purchase(AdsConfig.REMOVE_ADS_ID)
		if int(r.get("response_code", BillingClient.BillingResponseCode.ERROR)) != BillingClient.BillingResponseCode.OK:
			notice.emit("La tienda no está lista todavía. Intenta de nuevo en un momento.")
			_billing.query_product_details(PackedStringArray([AdsConfig.REMOVE_ADS_ID]), BillingClient.ProductType.INAPP)
			_finish_purchase(false)
		return
	_simulated_purchase(done)


# ---------------------------------------------------------------- Simulación (PC)

func _simulated_purchase(done: Callable) -> void:
	var o := _overlay()
	var layer: CanvasLayer = o[0]
	var box: VBoxContainer = o[1]
	_label(box, "Quitar anuncios", 44)
	_label(box, "Compra simulada de %s. En Android se abre la ventana de pago de Google Play." % remove_ads_price, 26)
	var ok := UI.button("Confirmar compra simulada", 30)
	box.add_child(ok)
	var cancel := UI.button("Cancelar", 30, "ghost")
	box.add_child(cancel)
	ok.pressed.connect(func():
		layer.queue_free()
		busy = false
		_grant_remove_ads()
		Sfx.play("coin")
		done.call(true))
	cancel.pressed.connect(func():
		layer.queue_free()
		busy = false
		done.call(false))


func _overlay() -> Array:
	busy = true
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var pc := UI.panel()
	pc.custom_minimum_size = Vector2(580, 0)
	center.add_child(pc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	pc.add_child(box)
	return [layer, box]


func _label(box: VBoxContainer, txt: String, size: int) -> void:
	var l := UI.label(txt, size, Catalog.c(Save.art(), "ink"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)


func _fake_ad(title: String) -> void:
	var o := _overlay()
	var layer: CanvasLayer = o[0]
	var box: VBoxContainer = o[1]
	_label(box, title + " (simulado)", 36)
	_label(box, "En Android aquí se muestra un anuncio real de AdMob.", 24)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 26)
	box.add_child(bar)
	var tw := create_tween()
	tw.tween_property(bar, "value", 1.0, 3.0 if not OS.has_environment("FAST_ADS") else 0.1)
	await tw.finished
	layer.queue_free()
	busy = false
