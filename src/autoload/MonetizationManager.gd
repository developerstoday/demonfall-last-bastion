extends Node
## Optional AdMob & Google Play Billing integration boundary.
## IMPORTANT: Strictly disabled in development builds. Never shows fake ads or fake payments.
## Wire real `poing-godot-admob` / `GodotGooglePlayBilling` plugins only after providing real credentials.

signal rewarded_ad_completed(placement: String, earned: bool)
signal purchase_completed(sku: String, success: bool)

# Keep false until real AdMob App ID, Ad Unit IDs, and Play Console SKUs are configured & tested.
const MONETIZATION_ENABLED := false

# Placeholder identifiers (replace via secure build config before enabling in production)
const ADMOB_APP_ID_ANDROID := ""
const REWARDED_REVIVE_UNIT_ID := ""
const REWARDED_BONUS_UNIT_ID := ""
const SKU_REMOVE_ADS := "remove_ads_once"
const SKU_COSMETIC_BANNER := "cosmetic_royal_gold"

var _admob_plugin: Object = null
var _billing_plugin: Object = null

func _ready() -> void:
	if not MONETIZATION_ENABLED:
		return
	if Engine.has_singleton("PoingGodotAdMob"):
		_admob_plugin = Engine.get_singleton("PoingGodotAdMob")
	if Engine.has_singleton("GodotGooglePlayBilling"):
		_billing_plugin = Engine.get_singleton("GodotGooglePlayBilling")

func is_enabled() -> bool:
	return MONETIZATION_ENABLED and not bool(SaveManager.data.get("ads_removed", false))

func is_rewarded_ready(_placement: String) -> bool:
	if not MONETIZATION_ENABLED or _admob_plugin == null:
		return false
	if OS.get_name() != "Android":
		return false
	return false  # Return true only once real plugin callback confirms loaded ad.

func show_rewarded_ad(placement: String) -> void:
	# Strictly guarded: never show during active combat, never fake completion.
	if not is_rewarded_ready(placement):
		rewarded_ad_completed.emit(placement, false)
		return
	# Production hook: invoke real AdMob rewarded show() and emit from SDK reward callback.
	rewarded_ad_completed.emit(placement, false)

func is_billing_ready() -> bool:
	return MONETIZATION_ENABLED and _billing_plugin != null and OS.get_name() == "Android"

func purchase_sku(sku: String) -> void:
	if not is_billing_ready():
		purchase_completed.emit(sku, false)
		return
	# Production hook: invoke Google Play Billing launchBillingFlow(sku).
	purchase_completed.emit(sku, false)
