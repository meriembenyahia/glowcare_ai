import '../services/supabase_service.dart';

/// Access rules for the seller and developer portals.
///
/// The e-mail list is only a convenient first filter. The definitive check is
/// [isVerifiedAdmin], which also requires a real, verified Supabase session:
/// local preferences can be edited by anyone and must never grant access to
/// the developer console.
const Set<String> kAdminEmails = {
  'admin@glowcare.dz',
  'dev@glowcare.dz',
  'admin@glowcare.com',
  // Admin 1 / Admin 2 accounts (created in Supabase Auth).
  'admin1@glowcare.dz',
  'admin2@glowcare.dz',
};

/// Accounts allowed to manage the catalogue (add/edit/delete products),
/// orders and storefront reviews. Admin accounts are sellers by default.
/// Add each store owner's account e-mail to this list.
const Set<String> kSellerEmails = {
  ...kAdminEmails,
  'seller@glowcare.dz',
};

bool isAdminEmail(String? email) {
  final normalized = (email ?? '').trim().toLowerCase();
  if (normalized.isEmpty) return false;
  return kAdminEmails.contains(normalized);
}

/// True when the e-mail belongs to a store owner account. Combined with a
/// signed-in session it unlocks the merchant console.
bool isSellerEmail(String? email) {
  final normalized = (email ?? '').trim().toLowerCase();
  if (normalized.isEmpty) return false;
  return kSellerEmails.contains(normalized);
}

/// Returns true only for a signed-in Supabase user whose verified e-mail is on
/// the administrator list. Safe to use from UI gating code.
bool isVerifiedAdmin(String? email) {
  if (!SupabaseService.isInitialized) return false;
  final user = SupabaseService.currentUser;
  if (user == null) return false;

  final normalized = (email ?? '').trim().toLowerCase();
  final verified = (user.email ?? '').trim().toLowerCase();
  if (normalized.isEmpty || verified != normalized) return false;
  return isAdminEmail(verified);
}
