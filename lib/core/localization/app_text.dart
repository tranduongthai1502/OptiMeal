import 'package:flutter/material.dart' as material;

/// Text widget that resolves fixed app copy against the active MaterialApp locale.
///
/// Domain data supplied by users is left untouched unless it matches a known UI
/// label. This lets existing screens follow the language preference as they are
/// migrated without changing their layout or interaction behavior.
class AppText extends material.StatelessWidget {
  const AppText(
    String data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.semanticsIdentifier,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  })  : data = data,
        textSpan = null;

  const AppText.rich(
    material.InlineSpan textSpan, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.semanticsIdentifier,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  })  : data = null,
        textSpan = textSpan;

  final String? data;
  final material.InlineSpan? textSpan;
  final material.TextStyle? style;
  final material.StrutStyle? strutStyle;
  final material.TextAlign? textAlign;
  final material.TextDirection? textDirection;
  final material.Locale? locale;
  final bool? softWrap;
  final material.TextOverflow? overflow;
  final material.TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final String? semanticsIdentifier;
  final material.TextWidthBasis? textWidthBasis;
  final material.TextHeightBehavior? textHeightBehavior;
  final material.Color? selectionColor;

  @override
  material.Widget build(material.BuildContext context) {
    final languageCode = material.Localizations.localeOf(context).languageCode;
    final resolvedData = data == null ? null : _translate(data!, languageCode);
    final resolvedSpan =
        textSpan == null ? null : _translateSpan(textSpan!, languageCode);
    final resolvedSemantics = semanticsLabel == null
        ? null
        : _translate(semanticsLabel!, languageCode);

    if (resolvedData != null) {
      return material.Text(
        resolvedData,
        key: key,
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        softWrap: softWrap,
        overflow: overflow,
        textScaler: textScaler,
        maxLines: maxLines,
        semanticsLabel: resolvedSemantics,
        semanticsIdentifier: semanticsIdentifier,
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
        selectionColor: selectionColor,
      );
    }

    return material.Text.rich(
      resolvedSpan!,
      key: key,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: resolvedSemantics,
      semanticsIdentifier: semanticsIdentifier,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}

material.InlineSpan _translateSpan(
  material.InlineSpan span,
  String languageCode,
) {
  if (span is! material.TextSpan) return span;
  return material.TextSpan(
    text: span.text == null ? null : _translate(span.text!, languageCode),
    children: span.children
        ?.map((child) => _translateSpan(child, languageCode))
        .toList(),
    style: span.style,
    recognizer: span.recognizer,
    mouseCursor: span.mouseCursor,
    onEnter: span.onEnter,
    onExit: span.onExit,
    semanticsLabel: span.semanticsLabel == null
        ? null
        : _translate(span.semanticsLabel!, languageCode),
    locale: span.locale,
    spellOut: span.spellOut,
  );
}

String _translate(String source, String languageCode) {
  final exact =
      languageCode == 'en' ? _englishCopy[source] : _vietnameseCopy[source];
  if (exact != null) return exact;

  if (languageCode != 'en') {
    final photoLimit =
        RegExp(r'^Up to (.+) photos are allowed here\.$').firstMatch(source);
    if (photoLimit != null) {
      return 'Tối đa ${photoLimit.group(1)} ảnh cho mục này.';
    }
    final reservationMatch =
        RegExp(r'^Reservation code: (.+)$').firstMatch(source);
    if (reservationMatch != null) {
      return 'Mã giữ chỗ: ${reservationMatch.group(1)}';
    }
    if (source.startsWith('Available until: ')) {
      return 'Hiển thị đến: ${source.substring('Available until: '.length)}';
    }
    if (source.startsWith('Quantity: ')) {
      return 'Số lượng: ${source.substring('Quantity: '.length)}';
    }
    if (source.startsWith('Location: ')) {
      return 'Địa điểm: ${source.substring('Location: '.length)}';
    }
    if (source.startsWith('Error: ')) {
      return 'Lỗi: ${source.substring('Error: '.length)}';
    }
    if (source.startsWith('Remaining: ')) {
      return 'Còn ${source.substring('Remaining: '.length)}';
    }
    if (source.startsWith('Distance: ')) {
      return 'Cách bạn: ${source.substring('Distance: '.length)}';
    }
    if (source.startsWith('Pickup location selected (')) {
      return 'Đã chọn vị trí bàn giao (${source.substring('Pickup location selected ('.length)}';
    }
    if (source.startsWith('Could not load food listings: ')) {
      return 'Không tải được tin thực phẩm: ${source.substring('Could not load food listings: '.length)}';
    }
    if (source.startsWith('Could not generate suggestions right now: ')) {
      return 'Không thể tạo gợi ý lúc này: ${source.substring('Could not generate suggestions right now: '.length)}';
    }
    return _commonVietnameseDynamicCopy[source] ?? source;
  }

  final match = RegExp(r'^Tối đa (.+) ảnh cho mục này\.$').firstMatch(source);
  if (match != null) return 'Up to ${match.group(1)} photos are allowed here.';
  if (source.startsWith('Không tải được tin thực phẩm: ')) {
    return 'Could not load food listings: ${source.substring('Không tải được tin thực phẩm: '.length)}';
  }
  if (source.startsWith('Không thể tạo gợi ý lúc này: ')) {
    return 'Could not generate suggestions right now: ${source.substring('Không thể tạo gợi ý lúc này: '.length)}';
  }
  if (source.startsWith('Không tìm thấy trang: ')) {
    return 'Page not found: ${source.substring('Không tìm thấy trang: '.length)}';
  }
  if (source.startsWith('Checklist nguyên liệu & gia vị (') &&
      source.endsWith(' suất):')) {
    final servings = source.substring(
      'Checklist nguyên liệu & gia vị ('.length,
      source.length - ' suất):'.length,
    );
    return 'Ingredient and seasoning checklist ($servings servings):';
  }
  if (source.startsWith('Lỗi chọn ảnh: ')) {
    return 'Could not select image: ${source.substring('Lỗi chọn ảnh: '.length)}';
  }
  if (source.startsWith('Chưa có dữ liệu cửa hàng cho mã ')) {
    return 'No store data found for ID ${source.substring('Chưa có dữ liệu cửa hàng cho mã '.length)}';
  }
  if (source.startsWith('Hiển thị đến: ')) {
    return 'Available until: ${source.substring('Hiển thị đến: '.length)}';
  }
  if (source.startsWith('Địa điểm: ')) {
    return 'Location: ${source.substring('Địa điểm: '.length)}';
  }
  if (source.startsWith('Đánh giá ')) {
    return 'Review ${source.substring('Đánh giá '.length)}';
  }
  if (source.startsWith('Hãy thêm ít nhất ')) {
    return 'Please add at least one ingredient first.';
  }
  if (source.startsWith('Suất ăn: ')) {
    return 'Servings: ${source.substring('Suất ăn: '.length).replaceAll(' người', ' people')}';
  }
  if (source.startsWith('Thời gian: ')) {
    return 'Time: ${source.substring('Thời gian: '.length).replaceAll(' phút', ' min')}';
  }
  if (source.startsWith('Số lượng: ')) {
    return 'Quantity: ${source.substring('Số lượng: '.length)}';
  }
  if (source.startsWith('Mã giữ chỗ: ')) {
    return 'Reservation code: ${source.substring('Mã giữ chỗ: '.length)}';
  }
  if (source.startsWith('Lỗi: ')) {
    return 'Error: ${source.substring('Lỗi: '.length)}';
  }
  if (source.startsWith('Hạn sử dụng: ')) {
    return 'Use by: ${source.substring('Hạn sử dụng: '.length)}';
  }
  if (source.startsWith('Khung giờ nhận: ')) {
    return 'Pickup window: ${source.substring('Khung giờ nhận: '.length)}';
  }
  if (source.startsWith('Còn ') && source.endsWith('h')) {
    return 'Remaining: ${source.substring(4)}';
  }
  if (source.startsWith('Cách bạn: ')) {
    return 'Distance: ${source.substring('Cách bạn: '.length)}';
  }
  if (source.startsWith('Đã chọn vị trí bàn giao (Cách bạn ')) {
    return 'Pickup location selected (${source.substring('Đã chọn vị trí bàn giao (Cách bạn '.length)}';
  }
  return _commonDynamicCopy[source] ?? source;
}

String localizeAppText(material.BuildContext context, String source) =>
    _translate(source, material.Localizations.localeOf(context).languageCode);

const Map<String, String> _englishCopy = {
  'Không có kết nối mạng. Vui lòng kiểm tra Wi-Fi hoặc 4G.':
      'No internet connection. Check your Wi-Fi or mobile data.',
  'Đã xảy ra lỗi từ máy chủ. Vui lòng thử lại sau.':
      'A server error occurred. Please try again later.',
  'Xác thực không thành công. Vui lòng đăng nhập lại.':
      'Authentication failed. Please sign in again.',
  'Mã OTP không hợp lệ hoặc đã hết hạn.':
      'The verification code is invalid or has expired.',
  'Lỗi lưu trữ cục bộ.': 'Local storage error.',
  'Không thể giữ chỗ cho thực phẩm này.':
      'Could not reserve this food listing.',
  'Thời gian giữ chỗ (20 phút) đã hết hạn.':
      'The 20-minute reservation has expired.',
  'Tài khoản của bạn đã bị giới hạn giữ chỗ do quá số lần vắng mặt (no-show).':
      'Your account cannot make reservations because you exceeded the no-show limit.',
  'Ứng dụng cần quyền truy cập để thực hiện tác vụ này.':
      'The app needs permission to perform this action.',
  'Thử lại': 'Try again',
  'Hồ sơ cửa hàng đối tác': 'Partner store profile',
  'Còn thực phẩm': 'Available',
  'Đang giữ chỗ': 'Reserved',
  'Đã hoàn tất': 'Completed',
  'Đã hết hạn': 'Expired',
  'MIỄN PHÍ': 'FREE',
  'Xác thực OTP': 'Verify OTP',
  'OTP phải gồm đúng 6 chữ số.': 'The OTP must contain exactly 6 digits.',
  'Không tìm thấy số điện thoại. Vui lòng đăng nhập lại.':
      'Phone number not found. Please sign in again.',
  'Nhập mã xác nhận': 'Enter verification code',
  'Mã OTP 6 số đã được gửi qua tin nhắn SMS đến số điện thoại của bạn.':
      'A 6-digit verification code was sent to your phone by SMS.',
  'Chưa nhận được mã? Gửi lại': 'Didn’t receive a code? Resend',
  'Vui lòng đăng nhập để gửi tin nhắn.': 'Please sign in to send a message.',
  'Trao đổi lấy thực phẩm': 'Food exchange chat',
  'Tự đến lấy (Self-pickup)': 'Self-pickup',
  'Chưa có tin nhắn.': 'No messages yet.',
  'Chưa có tin thực phẩm nào được ghim. Bạn hãy là người đầu tiên ghim thực phẩm nhé!':
      'No food listings yet. Be the first to share one!',
  'Chọn ảnh từ thư viện': 'Choose from gallery',
  'Vui lòng chọn vị trí trên bản đồ.': 'Please select a location on the map.',
  'Vui lòng đăng nhập trước khi đăng tin.':
      'Please sign in before creating a listing.',
  'Vui lòng chọn vai trò trước khi đăng tin.':
      'Please choose a role before creating a listing.',
  'Đăng tin và ghim vị trí lên bản đồ thành công!':
      'Listing created and pinned to the map successfully!',
  'Ghim mẻ thực phẩm / Điểm phát': 'Share food / meal pickup point',
  'Vị trí ghim trên Bản đồ *': 'Pinned map location *',
  'Bấm để chọn vị trí trên bản đồ': 'Tap to choose a map location',
  'Đã chọn vị trí ✓': 'Location selected ✓',
  'Danh mục phân loại *': 'Category *',
  'Tặng 0đ': 'Free',
  'Giá cứu hộ': 'Rescue price',
  'Cảnh báo dị ứng thực phẩm (nếu có):': 'Food allergen warnings (if any):',
  'Thêm ảnh': 'Add photos',
  'Yêu cầu đăng nhập': 'Sign-in required',
  'Bạn cần đăng nhập bằng số điện thoại để ghim mẻ thực phẩm hoặc điểm phát cơm lên bản đồ. Điều này giúp bảo đảm tính xác thực và thông tin liên hệ cho người nhận.':
      'Please sign in to pin a food listing or meal pickup point. This helps verify listings and provide contact details for recipients.',
  'Chọn vai trò của bạn': 'Choose your role',
  'Vui lòng chọn vai trò (Cá nhân/Hộ gia đình, Cửa hàng/Quán ăn hoặc Bếp từ thiện) để kích hoạt quyền đăng mẻ thực phẩm.':
      'Choose a role (Individual/Household, Store/Restaurant, or Community Kitchen) to create food listings.',
  'Chi tiết thực phẩm': 'Food details',
  'Mô tả thực phẩm': 'Food description',
  'Thông tin tự đến lấy (Self-pickup)': 'Self-pickup information',
  'Thành phần có thể gây dị ứng': 'Possible allergens',
  'Vui lòng đăng nhập để giữ chỗ.': 'Please sign in to reserve this listing.',
  'Bạn không thể giữ chỗ cho tin của mình.':
      'You cannot reserve your own listing.',
  'Chọn điểm bàn giao trên Bản đồ': 'Choose a handoff point on the map',
  'Đang định vị địa chỉ thực tế...': 'Finding the address...',
  'Xác nhận điểm bàn giao này': 'Confirm this handoff point',
  'Đang tải đơn thực phẩm...': 'Loading food listings...',
  'Không tải được dữ liệu. Kiểm tra mạng.':
      'Could not load data. Check your connection.',
  'Đang tính tuyến đường...': 'Calculating route...',
  'Chưa lấy được vị trí GPS. Hãy bật GPS và thử lại.':
      'Could not get your GPS location. Turn on GPS and try again.',
  'Vui lòng bấm lên bản đồ để chọn vị trí.':
      'Tap the map to select a location.',
  'Chọn vị trí ghim đơn': 'Choose listing location',
  'Vị trí của tôi': 'My location',
  'Bấm lên bản đồ để đặt ghim vị trí đơn.':
      'Tap the map to pin the listing location.',
  'Xác nhận vị trí': 'Confirm location',
  'Đơn này đã hết hạn hoặc đã được nhận.':
      'This listing has expired or been claimed.',
  'Xem đường đi': 'Get directions',
  'App bản đồ': 'Maps app',
  'Hãy thêm ít nhất một nguyên liệu trước.':
      'Please add at least one ingredient first.',
  'Gợi ý món ăn từ Gemini': 'Gemini recipe suggestions',
  'Nguyên liệu': 'Ingredients',
  'Cách làm': 'Instructions',
  'Lưu ý an toàn': 'Food safety notes',
  'Đóng': 'Close',
  'Thêm nguyên liệu': 'Add ingredients',
  'Thêm': 'Add',
  'Gợi ý công thức với AI': 'AI recipe suggestions',
  'Tạo công thức từ món bạn đã nhận hoặc nguyên liệu tự nhập.':
      'Create recipes from food you received or ingredients you enter.',
  'Công thức đã tạo': 'Saved recipes',
  'Đã tạo công thức nhưng chưa lưu được trên thiết bị.':
      'The recipes were generated but could not be saved on this device.',
  'Món đã nhận & nguyên liệu': 'Received food & ingredients',
  'Món đã nhận hoàn tất được đồng bộ': 'Completed received food is synced',
  'Chưa có món nhận hoàn tất. Bạn có thể tự thêm nguyên liệu.':
      'No completed received food yet. You can add ingredients yourself.',
  'Số người ăn': 'Servings',
  'Món đã nhận được lấy từ lịch sử nhận món hoàn tất của bạn.':
      'Received food comes from your completed pickup history.',
  'Đã hết quota miễn phí — tạm dừng AI': 'Free quota used — AI paused',
  'Đang tạo gợi ý món ăn...': 'Generating recipe suggestions...',
  'Đã tạo gợi ý!': 'Suggestions created!',
  'Tạo gợi ý công thức ✨': 'Generate recipe suggestions ✨',
  'Chi tiết công thức nấu lớn': 'Recipe details',
  'Hướng dẫn sơ chế & An toàn vệ sinh (AI)':
      'AI preparation and food safety guide',
  'Quy trình chế biến chảo lớn (Batch Steps):': 'Large-batch cooking steps:',
  'Quay lại': 'Back',
  'Hủy': 'Cancel',
  'Bỏ qua': 'Skip',
  'Giữ chỗ nhận thực phẩm': 'Reserve this food',
  'Đã ghi nhận công thức vào ca nấu! Nguyên liệu đã được trừ khỏi kho lạnh.':
      'Recipe added to the cooking session. Ingredients were deducted from inventory.',
  'Giao dịch tự lấy thực phẩm diễn ra thế nào?':
      'How was your self-pickup experience?',
  'Gửi đánh giá': 'Submit review',
  'Xác nhận giao nhận thành công! Đã hoàn tất chia sẻ.':
      'Handoff confirmed. The food sharing is complete.',
  'Mã QR không khớp với lượt giữ chỗ này.':
      'This QR code does not match the reservation.',
  'Quét mã QR xác nhận': 'Scan QR code to confirm',
  'Hướng camera về phía mã QR trên điện thoại người nhận':
      'Point the camera at the QR code on the recipient’s phone.',
  'Thông tin giữ chỗ': 'Reservation details',
  'GIAO NHẬN THÀNH CÔNG': 'HANDOFF COMPLETE',
  'Cảm ơn bạn đã đồng hành cứu trợ thực phẩm cùng cộng đồng!':
      'Thank you for helping the community rescue food!',
  'ĐÃ HẾT HẠN GIỮ CHỖ': 'RESERVATION EXPIRED',
  'Thời gian giữ chỗ 20 phút đã kết thúc. Thực phẩm đã được trả lại danh sách cộng đồng.':
      'The 20-minute reservation expired. This food is available to the community again.',
  'Thời gian giữ chỗ còn lại (Tự đến lấy)': 'Time remaining (self-pickup)',
  'Vui lòng di chuyển đến địa điểm nhận trước khi đồng hồ về 00:00.':
      'Please arrive at the pickup location before the timer reaches 00:00.',
  'XÁC THỰC HAI CHIỀU (DOUBLE-HANDSHAKE)': 'TWO-WAY VERIFICATION',
  'Xuất trình mã này cho bên cho quét, hoặc bấm nút bên dưới để quét mã QR của bên cho để hoàn tất bàn giao.':
      'Show this code to the donor to scan, or use the button below to scan the donor’s QR code and complete the handoff.',
  'Quét mã của bên đối tác (Handshake)': 'Scan partner’s code',
  'Người cho quét mã xác nhận tại đây': 'Donor: scan to confirm here',
  'Đã hủy giữ chỗ.': 'Reservation cancelled.',
  'Hủy giữ chỗ (Nhường cho người khác)':
      'Cancel reservation (release to others)',
  'Food exchange history': 'Food exchange history',
  'Store profile': 'Store profile',
  'Reputation and no-show rules': 'Reputation and no-show rules',
  'Language: English': 'Language: English',
  'Log out': 'Log out',
  'Cài đặt': 'Settings',
  'Ngôn ngữ': 'Language',
  'Chọn ngôn ngữ hiển thị của OptiMeal.':
      'Choose the language used by OptiMeal.',
  'Tiếng Việt': 'Vietnamese',
  'Mặc định': 'Default',
  'English': 'English',
  'Settings': 'Settings',
  'Profile': 'Profile',
  'Help': 'Help',
  'Hồ sơ': 'Profile',
  'Trợ giúp': 'Help',
  'Đăng xuất': 'Log out',
  'Vị trí / Tài khoản': 'Location / Account',
  'Chưa xác định vị trí': 'Location unavailable',
  'Đã đăng nhập': 'Signed in',
  'Chưa đăng nhập': 'Not signed in',
  'Bật định vị để tìm món gần bạn': 'Enable location to find food near you',
  'Chia sẻ thực phẩm - Giảm thiểu lãng phí': 'Share food. Reduce waste.',
  'Share food. Reduce waste.': 'Share food. Reduce waste.',
  'Sign in / Sign up': 'Sign in / Sign up',
  'Continue to OptiMeal with your Google account.':
      'Continue to OptiMeal with your Google account.',
  'By signing in, you agree to OptiMeal’s Terms of Use and sustainable food protection policy.':
      'By signing in, you agree to OptiMeal’s Terms of Use and sustainable food protection policy.',
  'Đăng nhập thành công!': 'Signed in successfully!',
  'Tài khoản của bạn đã được xác thực. Chào mừng bạn đến với OptiMeal.':
      'Your account is verified. Welcome to OptiMeal.',
  'Tiếp tục': 'Continue',
  'Choose your role': 'Choose your role',
  'How will you use OptiMeal?': 'How will you use OptiMeal?',
  'Individual / Household': 'Individual / Household',
  'Store / Restaurant / Supermarket': 'Store / Restaurant / Supermarket',
  'Community Kitchen / Charity': 'Community Kitchen / Charity',
  'Chụp ảnh mới (Camera)': 'Take a new photo (Camera)',
  'Ảnh địa điểm nhận ngoài đời': 'Pickup location photos',
  'Hình ảnh mặt hàng / thực phẩm': 'Food item photos',
  'Chụp mặt tiền, cổng nhà, biển hiệu hoặc bàn nhận đồ để người nhận dễ tìm thấy.':
      'Photograph the storefront, entrance, sign, or pickup area so recipients can find it.',
  'Chụp mẻ nguyên liệu, đồ ăn, phần cơm hoặc quy cách đóng gói thực tế.':
      'Photograph the ingredients, food, meal portions, or actual packaging.',
  'Nhập số nhà, tên đường, phường/quận...':
      'Enter the house number, street, ward, or district...',
  'Địa chỉ bàn giao trực tiếp *': 'Pickup address *',
  'Mô tả chi tiết': 'Description',
  'Tình trạng, nguồn gốc, quy cách đóng gói...':
      'Condition, source, and packaging details...',
  'Số lượng *': 'Quantity *',
  'Đơn vị': 'Unit',
  'Hình thức': 'Listing type',
  'Giá cứu hộ (VND) *': 'Rescue price (VND) *',
  'Ví dụ: 15000': 'Example: 15000',
  'Nhận xét về độ tươi ngon, đúng hẹn, thái độ...':
      'Comment on freshness, punctuality, and service...',
  'Nhắn tin cho người cho thực phẩm...': 'Message the food donor...',
  'Ví dụ: Bí đỏ 500 g': 'Example: 500 g pumpkin',
  'Tên điểm phát cơm từ thiện *': 'Charity meal pickup point name *',
  'Tên mẻ nguyên liệu / thực phẩm *': 'Food or ingredient listing title *',
  'Ví dụ: Bếp Cơm Nụ Cười - Phát 150 suất cơm':
      'Example: Smiling Rice Kitchen - 150 meals',
  'Ví dụ: 30kg Bắp cải & Cà chua bi tươi':
      'Example: 30 kg of fresh cabbage and cherry tomatoes',
  'Vui lòng nhập địa chỉ bàn giao': 'Please enter the pickup address.',
  'Vui lòng nhập tên tiêu đề': 'Please enter a listing title.',
  'Số lượng > 0': 'Quantity must be greater than 0.',
  'Nhập giá > 0đ': 'Enter a price greater than 0 VND.',
  'Số điện thoại liên hệ': 'Contact phone number',
  'Ví dụ: 0912345678': 'Example: 0912345678',
  'Số điện thoại Việt Nam không hợp lệ. Hãy nhập đủ 10 chữ số.':
      'Enter a valid Vietnamese phone number with 10 digits.',
  'Tác động cộng đồng': 'Community impact',
  'Have leftover food?': 'Have leftover food?',
  'List surplus in 45 seconds & feed locals':
      'List surplus in 45 seconds & feed locals',
  'Post Now': 'Post Now',
  'Holding slot...': 'Holding slot...',
  'Reserved! QR in Profile': 'Reserved! QR in Profile',
  'Reserve (Self-Pickup)': 'Reserve (Self-Pickup)',
  'Portions Available': 'Portions Available',
  'Reserve Meal & Route': 'Reserve Meal & Route',
  'Search bread, meals, kitchens...': 'Search bread, meals, kitchens...',
  'Get started': 'Get started',
};

const Map<String, String> _commonDynamicCopy = {
  'Chưa cập nhật tên': 'Name not set',
  'Chưa có thông tin liên hệ': 'No contact information',
  'Cá nhân / Hộ gia đình': 'Individual / Household',
  'Cửa hàng / Nhà hàng / Siêu thị': 'Store / Restaurant / Supermarket',
  'Bếp ăn từ thiện / Điểm thiện nguyện': 'Community Kitchen / Charity',
  'Thực phẩm': 'Food',
  'Hải sản': 'Seafood',
  'Sữa': 'Dairy',
  'Đậu phộng': 'Peanuts',
  'Trứng': 'Eggs',
  'Đậu nành': 'Soy',
  'Rau củ': 'Vegetables',
  'Đồ khô': 'Dry goods',
  'Tươi sống': 'Fresh food',
  'Gia vị': 'Seasonings',
  'Đồ ăn': 'Food',
  'Trái cây': 'Fruit',
  'Bánh mì': 'Bread',
  'Bánh ngọt': 'Pastries',
  'Đồ uống': 'Beverages',
  'Thịt': 'Meat',
  'Cơm': 'Rice',
  'Rau củ & Nông sản': 'Vegetables & produce',
  'Đồ khô & Ngũ cốc': 'Dry goods & grains',
  'Đồ ăn nấu sẵn': 'Cooked meals',
  'Điểm phát cơm từ thiện': 'Charity meal pickup point',
  'Món chay': 'Vegetarian',
  'suất': 'meal',
  'phần': 'portion',
  'hộp': 'box',
};

final Map<String, String> _vietnameseCopy = <String, String>{
  for (final entry in _englishCopy.entries)
    if (entry.key != entry.value) entry.value: entry.key,
}..addAll({
    'See all': 'Xem tất cả',
    'COMMUNITY IMPACT': 'TÁC ĐỘNG CỘNG ĐỒNG',
    'Have leftover food?': 'Bạn còn thực phẩm dư?',
    'List surplus in 45 seconds & feed locals':
        'Đăng tin trong 45 giây và chia sẻ với cộng đồng',
    'Post Now': 'Đăng ngay',
    'Holding slot...': 'Đang giữ chỗ...',
    'Reserved! QR in Profile': 'Đã giữ chỗ! Xem mã QR trong Hồ sơ',
    'Reserve (Self-Pickup)': 'Giữ chỗ (Tự đến lấy)',
    'Portions Available': 'Số phần ăn còn lại',
    'Reserve Meal & Route': 'Giữ phần ăn & xem đường đi',
    'Search bread, meals, kitchens...': 'Tìm bánh mì, món ăn, bếp ăn...',
    'Name not set': 'Chưa cập nhật tên',
    'No contact information': 'Chưa có thông tin liên hệ',
    'Location unavailable': 'Chưa xác định vị trí',
    'Signed in': 'Đã đăng nhập',
    'Not signed in': 'Chưa đăng nhập',
    'Enable location to find food near you': 'Bật định vị để tìm món gần bạn',
    'Share food. Reduce waste.': 'Chia sẻ thực phẩm - Giảm thiểu lãng phí',
    'Sign in / Sign up': 'Đăng nhập / Đăng ký',
    'Continue to OptiMeal with your Google account.':
        'Dùng tài khoản Google để tiếp tục với OptiMeal.',
    'By signing in, you agree to OptiMeal’s Terms of Use and sustainable food protection policy.':
        'Bằng việc đăng nhập, bạn đồng ý với Điều khoản sử dụng và Chính sách bảo vệ thực phẩm bền vững của OptiMeal.',
    'Continue with Google': 'Tiếp tục với Google',
    'Connecting to Google...': 'Đang kết nối Google...',
    'Signed in successfully!': 'Đăng nhập thành công!',
    'Your account is verified. Welcome to OptiMeal.':
        'Tài khoản của bạn đã được xác thực. Chào mừng bạn đến với OptiMeal.',
    'Continue': 'Tiếp tục',
    'Choose your role': 'Chọn vai trò sử dụng',
    'How will you use OptiMeal?': 'Bạn tham gia OptiMeal với tư cách nào?',
    'This helps us tailor the food-sharing experience to you.':
        'Điều này giúp chúng tôi cá nhân hóa trải nghiệm chia sẻ thực phẩm phù hợp với bạn.',
    'Individual / Household': 'Cá nhân / Hộ gia đình',
    'Share surplus food or find free and affordable meals nearby.':
        'Chia sẻ thức ăn còn dư hoặc tìm kiếm món ăn miễn phí/giá rẻ quanh bạn.',
    'Store / Restaurant / Supermarket': 'Cửa hàng / Nhà hàng / Siêu thị',
    'Rescue end-of-day food and reduce waste at your business.':
        'Giải cứu thực phẩm cuối ngày và giảm lãng phí tại cơ sở của bạn.',
    'Community Kitchen / Charity': 'Bếp ăn từ thiện / Điểm thiện nguyện',
    'Receive bulk ingredients to prepare charity meals and share free meal locations.':
        'Nhận nguyên liệu số lượng lớn để nấu suất ăn từ thiện và chia sẻ điểm phát cơm miễn phí.',
    'Store / business name': 'Tên cửa hàng / thương hiệu',
    'Charity / organization name': 'Tên bếp ăn từ thiện / Tổ chức',
    'Your name': 'Họ và tên của bạn',
    'Please enter your name': 'Vui lòng nhập tên của bạn',
    'Get started': 'Bắt đầu sử dụng',
    'Food exchange history': 'Lịch sử trao đổi thực phẩm',
    'Store profile': 'Hồ sơ cửa hàng',
    'Reputation and no-show rules': 'Quy tắc uy tín & phòng tránh No-show',
    'Language: English': 'Ngôn ngữ: Tiếng Anh',
    'Log out': 'Đăng xuất',
    'Settings': 'Cài đặt',
    'Language': 'Ngôn ngữ',
    'Choose the language used by OptiMeal.':
        'Chọn ngôn ngữ hiển thị của OptiMeal.',
    'Vietnamese': 'Tiếng Việt',
    'Default': 'Mặc định',
    'English': 'Tiếng Anh',
    'Profile': 'Hồ sơ',
    'Help': 'Trợ giúp',
    'Location / Account': 'Vị trí / Tài khoản',
    'Open account menu': 'Mở menu tài khoản',
    'Close account menu': 'Đóng menu tài khoản',
    'Account information': 'Thông tin tài khoản',
    'Food description': 'Mô tả thực phẩm',
    'Self-pickup information': 'Thông tin tự đến lấy (Self-pickup)',
    'Possible allergens': 'Thành phần có thể gây dị ứng',
  });

const Map<String, String> _commonVietnameseDynamicCopy = {
  'Try again': 'Thử lại',
  'Close': 'Đóng',
  'Cancel': 'Hủy',
  'Add': 'Thêm',
  'Ingredients': 'Nguyên liệu',
  'Instructions': 'Cách làm',
  'FREE': 'MIỄN PHÍ',
  'Available': 'Còn thực phẩm',
  'Reserved': 'Đang giữ chỗ',
  'Completed': 'Đã hoàn tất',
  'Expired': 'Đã hết hạn',
  'Seafood': 'Hải sản',
  'Dairy': 'Sữa',
  'Peanuts': 'Đậu phộng',
  'Eggs': 'Trứng',
  'Soy': 'Đậu nành',
  'Vegetables': 'Rau củ',
  'Dry goods': 'Đồ khô',
  'Fresh food': 'Tươi sống',
  'Seasonings': 'Gia vị',
  'Fruit': 'Trái cây',
  'Bread': 'Bánh mì',
  'Pastries': 'Bánh ngọt',
  'Beverages': 'Đồ uống',
  'Meat': 'Thịt',
  'Rice': 'Cơm',
  'Food': 'Thực phẩm',
  'Vegetarian': 'Món chay',
};
