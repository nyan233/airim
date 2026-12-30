import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';

import '../generated/bot/api.pb.dart' as bot;
import '../generated/client/bindings.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/message/api.pb.dart' as msg;
import '../generated/user/api.pb.dart' as user;
import 'chat_model.dart';
import 'client_issue.dart';

/// A picker, profile or permission sheet must never act on a later login.
class SocialSession {
  final ChatModel model;
  final Int64 owner;
  final String _token;
  SocialSession(this.model)
    : owner = model.myId,
      _token = model.state.session.sessionToken;
  bool get current =>
      !model.disposed &&
      model.loggedIn &&
      owner == model.myId &&
      _token == model.state.session.sessionToken;
  void check() {
    if (!current) throw ClientIssue.accountSwitched;
  }

  Future<T> call<T>(
    String route,
    GeneratedMessage input,
    T Function(List<int>) read,
  ) async {
    check();
    final result = await model.call(route, input, read);
    check();
    return result;
  }

  Future<user.SearchProfilesResponse> search(String name, String cursor) =>
      call(
        'user/SearchProfiles',
        user.SearchProfilesRequest(name: name.trim(), cursor: cursor),
        user.SearchProfilesResponse.fromBuffer,
      );
  Future<RuntimeContactPreview> profile(Int64 id) async {
    if (id == owner) {
      // GetMyProfile also updates the runtime session used by future snapshots.
      check();
      final mine = await model.myProfile();
      check();
      return RuntimeContactPreview(profile: mine.profile);
    }
    final requestedWith = (profile: model.profiles['$id']);
    final result = await call(
      'runtime/ContactProfile',
      RuntimeContactTarget(ownerId: owner, peerId: id),
      RuntimeContactPreview.fromBuffer,
    );
    if (result.profile.id != id) throw ClientIssue.invalidMetadata;
    result.profile = model.rememberProfile(
      result.profile,
      requestedWith: requestedWith,
    );
    return result;
  }

  Future<contact.Contact> apply(Int64 id) async {
    final result = await call(
      'runtime/ApplyContact',
      RuntimeContactTarget(ownerId: owner, peerId: id),
      contact.ContactResponse.fromBuffer,
    );
    return result.contact;
  }

  Future<RuntimeContactImage> qr(bool refresh) => call(
    'runtime/ContactQR',
    user.IssueContactQRRequest(refresh: refresh),
    RuntimeContactImage.fromBuffer,
  );
  Future<Int64> scan(List<int> bytes) async {
    final result = await call(
      'runtime/ScanContactQR',
      RuntimeContactImage(image: bytes),
      user.ProfileResponse.fromBuffer,
    );
    return result.profile.id;
  }

  Future<Int64?> scanFrame(List<int> bytes) async {
    final result = await call(
      'runtime/ScanContactFrame',
      RuntimeContactImage(image: bytes),
      user.ProfileResponse.fromBuffer,
    );
    return result.hasProfile() ? result.profile.id : null;
  }

  Future<void> sendCard(
    ConversationState chat,
    Int64 id,
    String request,
  ) async {
    if (chat.groupId.isNotEmpty || id == chat.peerId || id == owner) {
      throw ClientIssue.chooseOtherFriend;
    }
    await send(
      msg.SendRequest(
        peerId: chat.peerId,
        clientMsgId: request,
        kind: msg.Kind.KIND_CONTACT_CARD,
        content: msg.MessageContent(
          contactCard: msg.ContactCardContent(contactId: id),
        ),
      ),
    );
  }

  Future<void> mention(
    ConversationState chat,
    bot.Installation target,
    String text,
    String request,
  ) async {
    if (chat.groupId != target.groupId ||
        (chat.groupId.isEmpty && chat.peerId != target.peerId)) {
      throw ClientIssue.botNotInChat;
    }
    await send(
      msg.SendRequest(
        peerId: chat.peerId,
        groupId: chat.groupId,
        clientMsgId: request,
        kind: msg.Kind.KIND_RICH_TEXT,
        content: msg.MessageContent(
          richText: msg.RichTextContent(
            nodes: [
              msg.RichTextNode(
                text: '@${target.bot.username}',
                mentionUserId: target.peerId,
              ),
              msg.RichTextNode(text: ' $text'),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> send(msg.SendRequest request) async {
    check();
    request.sessionToken = _token;
    await model.submit(request);
    check();
  }

  Future<List<bot.Bot>> market(String query) async => (await call(
    'bot/ListMarket',
    bot.MarketRequest(sessionToken: _token, query: query.trim()),
    bot.BotsResponse.fromBuffer,
  )).bots;
  Future<bot.Bot> details(String id) async => (await call(
    'bot/GetBot',
    bot.ManageRequest(sessionToken: _token, botId: id),
    bot.BotResponse.fromBuffer,
  )).bot;
  Future<bot.Bot> invitation(String code, String group) async => (await call(
    'bot/PreviewInvitation',
    bot.InstallRequest(
      sessionToken: _token,
      invitationCode: code,
      groupId: group,
    ),
    bot.BotResponse.fromBuffer,
  )).bot;
  Future<List<bot.Installation>> installations(String group) async =>
      (await call(
        'bot/ListInstallations',
        bot.InstallRequest(sessionToken: _token, groupId: group),
        bot.InstallationsResponse.fromBuffer,
      )).installations;
  Future<bot.Installation> save(bot.InstallRequest request) async {
    final result = await call(
      request.installationId.isEmpty
          ? 'bot/InstallBot'
          : 'bot/UpdatePermissions',
      request.deepCopy()..sessionToken = _token,
      bot.InstallationResponse.fromBuffer,
    );
    return result.installation;
  }

  Future<void> remove(bot.Installation i) async {
    await call(
      'bot/RemoveBot',
      bot.InstallRequest(
        sessionToken: _token,
        installationId: i.installationId,
      ),
      bot.InstallationResponse.fromBuffer,
    );
  }

  Future<bot.MenuResponse> interactions(bot.Installation i) => call(
    'bot/GetInteractions',
    bot.InteractionRequest(
      sessionToken: _token,
      installationId: i.installationId,
    ),
    bot.MenuResponse.fromBuffer,
  );
  Future<void> invoke(
    bot.Installation i, {
    required bool command,
    required String name,
    required String arguments,
    required String request,
  }) async {
    await call(
      command ? 'bot/InvokeCommand' : 'bot/InvokeCallback',
      bot.InteractionRequest(
        sessionToken: _token,
        installationId: i.installationId,
        name: name,
        arguments: arguments,
        requestId: request,
      ),
      bot.InteractionResponse.fromBuffer,
    );
  }

  Future<void> cancel(ConversationState c, Int64 id) async {
    await call(
      'message/CancelStream',
      msg.MessageRequest(
        sessionToken: _token,
        peerId: c.peerId,
        groupId: c.groupId,
        msgId: id,
      ),
      msg.BlockResponse.fromBuffer,
    );
  }

  Future<List<msg.Block>> blocks(ConversationState c, Int64 id) async =>
      (await call(
        'runtime/ReadBlocks',
        msg.MessageRequest(peerId: c.peerId, groupId: c.groupId, msgId: id),
        msg.BlocksResponse.fromBuffer,
      )).blocks;
}
