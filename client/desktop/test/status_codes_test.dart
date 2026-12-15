import 'package:airim_desktop/generated/common/error.pb.dart' as common;
import 'package:airim_desktop/generated/infra/gateway/api.pb.dart' as gateway;
import 'package:airim_desktop/generated/message/api.pb.dart' as message;
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'missing status is success and negative system codes survive decoding',
    () {
      expect(
        message.MessageResponse().status.code,
        common.ErrorCode.SUCCESS.value,
      );
      // The original enum encoded -1 as a ten-byte varint. Gateway uses tag 1.
      final negativeOne = [...List.filled(9, 0xff), 0x01];
      final status = common.Status.fromBuffer([0x10, ...negativeOne]);
      final gatewayStatus = gateway.Status.fromBuffer([0x08, ...negativeOne]);
      expect(status.code, common.ErrorCode.SYSTEM_ERROR.value);
      expect(gatewayStatus.code, common.ErrorCode.SYSTEM_ERROR.value);
    },
  );

  test('message responses preserve codes belonging to another service', () {
    final code = user.ErrorCode.USER_INVITATION_CODE_USED.value;
    final response = message.MessageResponse(
      status: common.Status(source: 'user', code: code, message: 'used'),
    );
    final result = message.MessageResponse.fromBuffer(response.writeToBuffer());
    expect(result.status.source, 'user');
    expect(result.status.code, code);
    expect(result.status.message, 'used');
  });
}
