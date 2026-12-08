class_name AdsConfig
## Configuración de AdMob y Google Play. Cambia solo este archivo y el App ID.
##
## 1) App ID de AdMob (termina en ~NNNN): Proyecto → Configuración del proyecto →
##    General → Admob → Android → App Id. Hoy tiene el App ID de PRUEBA de Google.
## 2) IDs de los bloques de anuncios (terminan en /NNNN): pégalos abajo.
##
## Las compilaciones de depuración SIEMPRE usan los anuncios de prueba de Google,
## para que nunca hagas clic en tus propios anuncios reales (te pueden suspender).

const REWARDED_ANDROID := ""      # ej. "ca-app-pub-1234567890123456/1111111111"
const INTERSTITIAL_ANDROID := ""  # ej. "ca-app-pub-1234567890123456/2222222222"

## Producto de Google Play Console (Monetizar → Productos → Productos únicos).
const REMOVE_ADS_ID := "remove_ads"
const REMOVE_ADS_FALLBACK_PRICE := "US$2.99"

## Clasificación máxima de anuncios: "G" (todo público), "PG", "T" o "MA".
const MAX_AD_RATING := "PG"

const _TEST_REWARDED := "ca-app-pub-3940256099942544/5224354917"
const _TEST_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"


static func rewarded_id() -> String:
	return _pick(REWARDED_ANDROID, _TEST_REWARDED)


static func interstitial_id() -> String:
	return _pick(INTERSTITIAL_ANDROID, _TEST_INTERSTITIAL)


static func _pick(real: String, test: String) -> String:
	if OS.is_debug_build():
		return test
	if real == "":
		push_warning("AdsConfig: falta el ID real del bloque de anuncios; usando el de prueba (no genera ingresos).")
		return test
	return real
