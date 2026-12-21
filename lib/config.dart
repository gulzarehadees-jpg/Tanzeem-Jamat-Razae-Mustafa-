/// App settings. Edit this file if needed.
///
/// MAIN ADMIN NUMBER (PLACEHOLDER):
/// Replace '+910000000000' with the real mobile number of the Main Admin,
/// with country code, e.g. '+919876543210'.
/// The SAME number must also be put in firestore.rules (the line that
/// says mainAdminPhones) so the security rules match this list.
const List<String> mainAdminPhones = [
  '+910000000000', // PLACEHOLDER: Main Admin ka number yahan likhein
];

const String appTitle = 'Tanzeem Jamat Razae Mustafa';

/// Sub admin ko kya kya allow hoga (keys must match firestore.rules).
const String permModeratePosts = 'moderatePosts';
const String permManageChannels = 'manageChannels';
