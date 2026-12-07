import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The pin shown beside a saved address.
class AddressIcon extends StatelessWidget {
  const AddressIcon({super.key});

  static const String asset = 'assets/icons/address/type_other.svg';

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset(asset, width: 24.r, height: 24.r);
}
