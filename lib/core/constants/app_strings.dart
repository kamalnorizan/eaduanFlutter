/// Teks UI dalam Bahasa Melayu.
abstract final class AppStrings {
  static const String appName = 'e-Aduan';

  /// Nama pada skrin utama / senarai aplikasi terkini. Mesti sama dengan
  /// `android:label` dalam AndroidManifest.xml.
  static const String launcherName = 'e-Aduan SPR';
  static const String tagline = 'Saluran rasmi aduan awam';

  // Umum
  static const String loading = 'Sedang memuatkan…';
  static const String retry = 'Cuba Semula';
  static const String cancel = 'Batal';
  static const String save = 'Simpan';
  static const String seeAll = 'Lihat semua';
  static const String or = 'atau';

  // Auth
  static const String login = 'Log Masuk';
  static const String register = 'Daftar Akaun';
  static const String logout = 'Log Keluar';
  static const String back = 'Kembali';

  static const String loginSubtitle =
      'Selamat kembali. Sila log masuk untuk meneruskan.';
  static const String noAccount = 'Belum mempunyai akaun?';
  static const String registerNow = 'Daftar Sekarang';

  static const String registerSubtitle =
      'Isi maklumat diri anda untuk mula menghantar aduan.';
  static const String haveAccount = 'Sudah mempunyai akaun?';

  // Medan borang (ikut medan spesifikasi API)
  static const String fullName = 'Nama Penuh';
  static const String fullNameHint = 'Seperti dalam MyKad';
  static const String email = 'E-mel';
  static const String emailHint = 'nama@email.com';
  static const String password = 'Kata Laluan';
  static const String passwordHint = 'Masukkan kata laluan';
  static const String newPasswordHint = 'Minimum 8 aksara';
  static const String confirmPassword = 'Sahkan Kata Laluan';
  static const String confirmPasswordHint = 'Masukkan semula kata laluan';
  static const String showPassword = 'Papar kata laluan';
  static const String hidePassword = 'Sembunyi kata laluan';

  // Validasi
  static const String validationNameRequired = 'Sila masukkan nama penuh.';
  static const String validationNameTooLong =
      'Nama terlalu panjang (maksimum 255 aksara).';
  static const String validationEmailRequired = 'Sila masukkan e-mel.';
  static const String validationEmailInvalid = 'Format e-mel tidak sah.';
  static const String validationPasswordRequired = 'Sila masukkan kata laluan.';
  static const String validationPasswordTooShort =
      'Kata laluan mestilah sekurang-kurangnya 8 aksara.';
  static const String validationConfirmRequired =
      'Sila sahkan kata laluan anda.';
  static const String validationConfirmMismatch =
      'Pengesahan kata laluan tidak sepadan.';

  // Proses / sesi
  static const String processing = 'Sedang Diproses…';
  static const String checkingSession = 'Menyemak sesi…';
  static const String registerSuccessPleaseLogin =
      'Akaun berjaya didaftarkan. Sila log masuk.';
  static const String sessionCheckFailed = 'Sesi tidak dapat disemak.';

  // Navigasi bawah
  static const String navHome = 'Utama';
  static const String navComplaints = 'Aduan';
  static const String navSearch = 'Semak';
  static const String navProfile = 'Profil';

  // Papan pemuka
  static const String complaintSummary = 'Ringkasan Aduan';
  static const String summaryTotal = 'Jumlah';
  static const String summaryUnavailable = 'Ringkasan tidak dapat dimuatkan.';
  static const String submitNewComplaint = 'Hantar Aduan Baharu';

  // Borang aduan baharu
  static const String newComplaintSubtitle =
      'Lengkapkan maklumat aduan anda. Medan bertanda * wajib diisi.';
  static const String categoryLabel = 'Kategori *';
  static const String categoryHint = 'Pilih kategori aduan';
  static const String categoriesLoading = 'Memuatkan kategori…';
  static const String titleLabel = 'Tajuk *';
  static const String titleHint = 'Cth: Lampu jalan tidak menyala';
  static const String descriptionLabel = 'Keterangan *';
  static const String descriptionHint =
      'Terangkan masalah, sejak bila dan kesannya';
  static const String locationLabel = 'Lokasi (pilihan)';
  static const String locationHint = 'Cth: Jalan Mawar 3, berhampiran surau';
  static const String imagesLabel = 'Gambar (pilihan)';
  static const String imagesHelp =
      'Maksimum 3 gambar. JPG, PNG atau WebP, tidak melebihi 2 MB setiap satu.';
  static const String addImage = 'Tambah';
  static const String removeImage = 'Buang gambar';
  static const String takePhoto = 'Ambil Gambar';
  static const String chooseFromGallery = 'Pilih dari Galeri';
  // Ambil Gambar (geo tag)
  static const String captureCancelled = 'Tangkapan gambar dibatalkan.';
  static const String captureFailed =
      'Gambar tidak dapat diambil. Sila cuba lagi.';
  static const String gpsDisabledTitle = 'GPS dimatikan';
  static const String gpsDisabledMessage =
      'Hidupkan perkhidmatan lokasi (GPS) untuk menanda lokasi pada gambar, '
      'kemudian cuba Ambil Gambar sekali lagi.';
  static const String locationFilledAddress =
      'Lokasi diisi daripada alamat geo tag gambar.';
  static const String locationFilledCoordinates =
      'Alamat tidak ditemui; Lokasi diisi dengan koordinat gambar.';
  static const String geoLocationUnavailable =
      'Gambar dilampirkan, tetapi lokasinya tidak dapat diperoleh. '
      'Sila isi Lokasi secara manual.';
  static const String locationKeptManual = 'Lokasi yang anda isi dikekalkan.';
  static const String useGeoLocation = 'Guna lokasi gambar';
  static const String openLocationSettings = 'Buka Tetapan Lokasi';
  static const String openAppSettings = 'Buka Tetapan';
  static const String locationPermissionTitle = 'Kebenaran lokasi diperlukan';
  static const String locationPermissionDenied =
      'Kebenaran lokasi ditolak. Lokasi diperlukan untuk geo tag gambar.';
  static const String locationPermissionPermanent =
      'Kebenaran lokasi telah ditolak secara kekal. Benarkan lokasi untuk '
      'e-Aduan dalam Tetapan peranti.';
  static const String cameraPermissionTitle = 'Kebenaran kamera diperlukan';
  static const String cameraPermissionDenied =
      'Kebenaran kamera ditolak. Kamera diperlukan untuk mengambil gambar.';
  static const String cameraPermissionPermanent =
      'Kebenaran kamera telah ditolak secara kekal. Benarkan kamera untuk '
      'e-Aduan dalam Tetapan peranti.';
  static const String pickerFailed =
      'Tidak dapat membuka kamera atau galeri. Semak kebenaran aplikasi.';
  static const String imageLimitReached = 'Maksimum 3 gambar sahaja.';
  static String imageInvalidType(String name) =>
      '$name: format tidak disokong (JPG, PNG atau WebP sahaja).';
  static String imageTooLarge(String name) => '$name: saiz melebihi 2 MB.';
  static const String submitComplaint = 'Hantar Aduan';
  static const String retryUpload = 'Cuba Semula Muat Naik';
  static const String viewComplaint = 'Lihat Aduan';
  static const String complaintSubmitted = 'Aduan telah dihantar';
  static String uploadsPending(int pending, int total) =>
      '$pending daripada $total gambar belum dimuat naik. Aduan anda '
      'sudah diterima; anda boleh cuba semula atau terus melihat aduan.';
  static const String complaintCreatedSuccess = 'Aduan berjaya dihantar.';
  static const String imageUploaded = 'Dimuat naik';
  static const String imageUploadFailed = 'Gagal';
  static const String validationCategoryRequired = 'Sila pilih kategori.';
  static const String validationTitleRequired = 'Sila masukkan tajuk aduan.';
  static const String validationDescriptionRequired =
      'Sila masukkan butiran aduan.';
  static const String validationMax255 = 'Tidak boleh melebihi 255 aksara.';
  static const String errorPayloadTooLarge =
      'Saiz gambar terlalu besar untuk dimuat naik.';
  static const String notAvailableYet = 'Belum tersedia';
  static const String helpNotAvailable =
      'Bantuan belum tersedia dalam fasa ini.';
  static const String shortcutCheckStatus = 'Semak Status';
  static const String shortcutMyComplaints = 'Aduan Saya';
  static const String shortcutHelp = 'Bantuan';
  static const String recentComplaints = 'Aduan Terkini';
  static const String noRecentComplaints =
      'Anda belum menghantar sebarang aduan.';

  // Aduan Saya / Semak
  static const String myComplaints = 'Aduan Saya';
  static const String myComplaintsSubtitle = 'Semua aduan yang anda hantar.';
  static const String searchComplaints = 'Semak Aduan';
  static const String searchComplaintsSubtitle =
      'Cari aduan anda mengikut tajuk.';
  static const String searchHint = 'Cari tajuk aduan';
  static const String clearSearch = 'Kosongkan carian';
  static const String filterAll = 'Semua';
  static const String filterCategory = 'Kategori';
  static const String allCategories = 'Semua kategori';
  static const String chooseCategory = 'Pilih Kategori';
  static const String categoriesFailed = 'Kategori tidak dapat dimuatkan.';
  static const String clearFilters = 'Kosongkan penapis';
  static const String emptyComplaints = 'Tiada aduan';
  static const String emptyComplaintsMessage =
      'Aduan yang anda hantar akan dipaparkan di sini.';
  static const String emptyFiltered = 'Tiada aduan sepadan';
  static const String emptyFilteredMessage =
      'Cuba tukar kata carian atau penapis.';
  static const String loadMoreFailed = 'Gagal memuatkan aduan seterusnya.';
  static String resultCount(int total) => '$total aduan';

  // Butiran aduan
  static const String complaintDetail = 'Butiran Aduan';
  static const String category = 'Kategori';
  static const String location = 'Lokasi';
  static const String submittedAt = 'Tarikh Dihantar';
  static const String updatedAt = 'Dikemas kini';
  static const String description = 'Keterangan';
  static const String images = 'Gambar';
  static const String noImages = 'Tiada gambar dilampirkan.';
  static const String imageFailed = 'Gambar tidak dapat dimuatkan';
  static const String reloadImages =
      'Pautan gambar mungkin telah tamat tempoh. Tarik ke bawah untuk muat semula.';
  static const String responses = 'Respons';
  static const String noResponses = 'Belum ada respons untuk aduan ini.';
  static const String closeImage = 'Tutup';
  static String imageOf(int index, int total) =>
      'Gambar $index daripada $total';

  // Profil
  static const String profile = 'Profil';
  static const String accountInfo = 'Maklumat Akaun';
  static const String role = 'Peranan';
  static const String memberSince = 'Tarikh Daftar';
  static const String roleUser = 'Pengguna';
  static const String roleAdmin = 'Pentadbir';

  static const String logoutConfirmTitle = 'Log keluar?';
  static const String logoutConfirmMessage =
      'Anda perlu log masuk semula untuk menggunakan e-Aduan.';

  static String greeting(DateTime now) {
    final h = now.hour;
    if (h < 12) return 'Selamat pagi,';
    if (h < 14) return 'Selamat tengah hari,';
    if (h < 19) return 'Selamat petang,';
    return 'Selamat malam,';
  }

  // Status aduan (nilai API: new, in_progress, resolved)
  static const String statusNew = 'Baharu';
  static const String statusInProgress = 'Dalam Tindakan';
  static const String statusResolved = 'Selesai';

  static String statusLabel(String status) => switch (status) {
    'in_progress' => statusInProgress,
    'resolved' => statusResolved,
    _ => statusNew,
  };

  // Ralat
  static const String errorGeneric = 'Ralat berlaku. Sila cuba lagi.';
  static const String errorNetwork =
      'Tiada sambungan internet. Sila semak rangkaian anda.';
  static const String errorUnauthorized =
      'Sesi anda telah tamat. Sila log masuk semula.';
  static const String errorTooManyRequests =
      'Terlalu banyak cubaan. Sila tunggu sebentar.';
  static String errorTooManyRequestsRetry(int seconds) =>
      'Terlalu banyak cubaan. Sila cuba lagi dalam $seconds saat.';
  static const String errorTimeout =
      'Pelayan mengambil masa terlalu lama. Sila cuba lagi.';
  static const String errorValidation = 'Sila semak maklumat yang diisi.';
  static const String errorServer =
      'Pelayan sedang menghadapi masalah. Sila cuba sebentar lagi.';
  static const String errorUnexpectedResponse =
      'Respons pelayan tidak dijangka. Sila cuba lagi.';
  static const String errorNotFound = 'Rekod tidak dijumpai.';
  static const String complaintLocked =
      'Aduan ini tidak lagi boleh dikemas kini kerana statusnya telah '
      'berubah. Butiran terkini telah dimuat semula.';

  // Kemaskini aduan
  static const String editComplaint = 'Kemaskini Aduan';
  static const String editComplaintSubtitle =
      'Anda boleh mengubah tajuk dan lokasi selagi aduan berstatus Baharu.';
  static const String saveChanges = 'Simpan Perubahan';
  static const String noChanges = 'Tiada perubahan untuk disimpan.';
  static const String complaintUpdated = 'Aduan berjaya dikemas kini.';
  static const String complaintNotFound =
      'Aduan tidak dijumpai atau bukan milik anda.';
}
