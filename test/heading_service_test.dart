import 'package:flutter_test/flutter_test.dart';

import 'package:hci_flutter/core/location/heading_service.dart';

void main() {
  // Ponsel rebah (layar menghadap atas): gravitasi hanya di sumbu z.
  const gravity = 9.81;

  test('atas ponsel menghadap utara menghasilkan 0 derajat', () {
    final heading = magneticHeading(
      ax: 0,
      ay: 0,
      az: gravity,
      mx: 0,
      my: 22,
      mz: -42,
    );

    expect(heading, isNotNull);
    expect(heading!, closeTo(0, 0.5));
  });

  test('atas ponsel menghadap timur menghasilkan 90 derajat', () {
    final heading = magneticHeading(
      ax: 0,
      ay: 0,
      az: gravity,
      mx: -22,
      my: 0,
      mz: -42,
    );

    expect(heading!, closeTo(90, 0.5));
  });

  test('atas ponsel menghadap selatan menghasilkan 180 derajat', () {
    final heading = magneticHeading(
      ax: 0,
      ay: 0,
      az: gravity,
      mx: 0,
      my: -22,
      mz: -42,
    );

    expect(heading!, closeTo(180, 0.5));
  });

  test('atas ponsel menghadap barat menghasilkan 270 derajat', () {
    final heading = magneticHeading(
      ax: 0,
      ay: 0,
      az: gravity,
      mx: 22,
      my: 0,
      mz: -42,
    );

    expect(heading!, closeTo(270, 0.5));
  });

  test('data sensor belum lengkap mengembalikan null', () {
    expect(
      magneticHeading(ax: 0, ay: 0, az: null, mx: 0, my: 22, mz: -42),
      isNull,
    );
    expect(
      magneticHeading(ax: 0, ay: 0, az: gravity, mx: null, my: 22, mz: -42),
      isNull,
    );
  });
}
