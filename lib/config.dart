/// App settings. Edit this file if needed.
///
/// MAIN ADMIN NUMBER:
/// Main Admin ka mobile number (country code ke saath) neeche list me hai.
/// Badalna ho to yahan aur firestore.rules dono me badlein.
/// The SAME number must also be put in firestore.rules (the line that
/// says mainAdminPhones) so the security rules match this list.
const List<String> mainAdminPhones = [
  '+918279824944', // Main Admin
];

const String appTitle = 'Tanzeem Jamat Razae Mustafa';

/// Sub admin ko kya kya allow hoga (keys must match firestore.rules).
const String permModeratePosts = 'moderatePosts';
const String permManageChannels = 'manageChannels';
