// This is a generated file - do not edit.
//
// Generated from user/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import '../infra/mq/api.pb.dart' as $1;
import 'api.pb.dart' as $2;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class userServiceBase extends $pb.GeneratedService {
  $async.Future<$2.ProfileResponse> createBotAccount(
      $pb.ServerContext ctx, $2.CreateBotAccountRequest request);
  $async.Future<$2.AuthResponse> register(
      $pb.ServerContext ctx, $2.RegisterRequest request);
  $async.Future<$2.AuthResponse> login(
      $pb.ServerContext ctx, $2.LoginRequest request);
  $async.Future<$2.LogoutResponse> logout(
      $pb.ServerContext ctx, $2.LogoutRequest request);
  $async.Future<$2.SearchProfilesResponse> searchProfiles(
      $pb.ServerContext ctx, $2.SearchProfilesRequest request);
  $async.Future<$2.ContactQRResponse> issueContactQR(
      $pb.ServerContext ctx, $2.IssueContactQRRequest request);
  $async.Future<$2.ProfileResponse> resolveContactQR(
      $pb.ServerContext ctx, $2.ResolveContactQRRequest request);
  $async.Future<$2.AllowedPeersResponse> allowedPeers(
      $pb.ServerContext ctx, $2.AllowedPeersRequest request);
  $async.Future<$2.ProfileResponse> getProfile(
      $pb.ServerContext ctx, $2.GetProfileRequest request);
  $async.Future<$2.MyProfileResponse> getMyProfile(
      $pb.ServerContext ctx, $2.GetMyProfileRequest request);
  $async.Future<$2.ProfileResponse> updateProfile(
      $pb.ServerContext ctx, $2.UpdateProfileRequest request);
  $async.Future<$2.ApplyAvatarUploadResponse> applyAvatarUpload(
      $pb.ServerContext ctx, $2.ApplyAvatarUploadRequest request);
  $async.Future<$2.ProfileResponse> setAvatar(
      $pb.ServerContext ctx, $2.SetAvatarRequest request);
  $async.Future<$2.InspectSessionResponse> inspectSession(
      $pb.ServerContext ctx, $2.InspectSessionRequest request);
  $async.Future<$2.ActiveSessionDevicesResponse> listActiveSessionDevices(
      $pb.ServerContext ctx, $2.ActiveSessionDevicesRequest request);
  $async.Future<$1.DeliveryResponse> handleDevicePresence(
      $pb.ServerContext ctx, $1.DeliveryRequest request);
  $async.Future<$2.DeviceRoutesResponse> listDeviceRoutes(
      $pb.ServerContext ctx, $2.DeviceRoutesRequest request);
  $async.Future<$2.AuthResponse> refreshSession(
      $pb.ServerContext ctx, $2.RefreshSessionRequest request);
  $async.Future<$2.PreferencesResponse> getConversationPreferences(
      $pb.ServerContext ctx, $2.GetConversationPreferencesRequest request);
  $async.Future<$2.PreferencesResponse> setConversationPreferences(
      $pb.ServerContext ctx, $2.SetConversationPreferencesRequest request);
  $async.Future<$2.BlockedUsersResponse> listBlockedUsers(
      $pb.ServerContext ctx, $2.ListBlockedUsersRequest request);
  $async.Future<$2.ChatPolicyResponse> getChatPolicy(
      $pb.ServerContext ctx, $2.ChatPolicyRequest request);
  $async.Future<$2.AdminUserResponse> adminGetUser(
      $pb.ServerContext ctx, $2.AdminGetUserRequest request);
  $async.Future<$2.AdminUsersResponse> adminListUsers(
      $pb.ServerContext ctx, $2.AdminListUsersRequest request);
  $async.Future<$2.AdminUserResponse> adminUpdateUser(
      $pb.ServerContext ctx, $2.AdminUpdateUserRequest request);
  $async.Future<$2.InvitationCodesResponse> adminGenerateInvitationCodes(
      $pb.ServerContext ctx, $2.AdminGenerateInvitationCodesRequest request);
  $async.Future<$2.InvitationCodesResponse> adminListInvitationCodes(
      $pb.ServerContext ctx, $2.AdminListInvitationCodesRequest request);
  $async.Future<$2.InvitationCodeResponse> adminDisableInvitationCode(
      $pb.ServerContext ctx, $2.AdminDisableInvitationCodeRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'CreateBotAccount':
        return $2.CreateBotAccountRequest();
      case 'Register':
        return $2.RegisterRequest();
      case 'Login':
        return $2.LoginRequest();
      case 'Logout':
        return $2.LogoutRequest();
      case 'SearchProfiles':
        return $2.SearchProfilesRequest();
      case 'IssueContactQR':
        return $2.IssueContactQRRequest();
      case 'ResolveContactQR':
        return $2.ResolveContactQRRequest();
      case 'AllowedPeers':
        return $2.AllowedPeersRequest();
      case 'GetProfile':
        return $2.GetProfileRequest();
      case 'GetMyProfile':
        return $2.GetMyProfileRequest();
      case 'UpdateProfile':
        return $2.UpdateProfileRequest();
      case 'ApplyAvatarUpload':
        return $2.ApplyAvatarUploadRequest();
      case 'SetAvatar':
        return $2.SetAvatarRequest();
      case 'InspectSession':
        return $2.InspectSessionRequest();
      case 'ListActiveSessionDevices':
        return $2.ActiveSessionDevicesRequest();
      case 'HandleDevicePresence':
        return $1.DeliveryRequest();
      case 'ListDeviceRoutes':
        return $2.DeviceRoutesRequest();
      case 'RefreshSession':
        return $2.RefreshSessionRequest();
      case 'GetConversationPreferences':
        return $2.GetConversationPreferencesRequest();
      case 'SetConversationPreferences':
        return $2.SetConversationPreferencesRequest();
      case 'ListBlockedUsers':
        return $2.ListBlockedUsersRequest();
      case 'GetChatPolicy':
        return $2.ChatPolicyRequest();
      case 'AdminGetUser':
        return $2.AdminGetUserRequest();
      case 'AdminListUsers':
        return $2.AdminListUsersRequest();
      case 'AdminUpdateUser':
        return $2.AdminUpdateUserRequest();
      case 'AdminGenerateInvitationCodes':
        return $2.AdminGenerateInvitationCodesRequest();
      case 'AdminListInvitationCodes':
        return $2.AdminListInvitationCodesRequest();
      case 'AdminDisableInvitationCode':
        return $2.AdminDisableInvitationCodeRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'CreateBotAccount':
        return createBotAccount(ctx, request as $2.CreateBotAccountRequest);
      case 'Register':
        return register(ctx, request as $2.RegisterRequest);
      case 'Login':
        return login(ctx, request as $2.LoginRequest);
      case 'Logout':
        return logout(ctx, request as $2.LogoutRequest);
      case 'SearchProfiles':
        return searchProfiles(ctx, request as $2.SearchProfilesRequest);
      case 'IssueContactQR':
        return issueContactQR(ctx, request as $2.IssueContactQRRequest);
      case 'ResolveContactQR':
        return resolveContactQR(ctx, request as $2.ResolveContactQRRequest);
      case 'AllowedPeers':
        return allowedPeers(ctx, request as $2.AllowedPeersRequest);
      case 'GetProfile':
        return getProfile(ctx, request as $2.GetProfileRequest);
      case 'GetMyProfile':
        return getMyProfile(ctx, request as $2.GetMyProfileRequest);
      case 'UpdateProfile':
        return updateProfile(ctx, request as $2.UpdateProfileRequest);
      case 'ApplyAvatarUpload':
        return applyAvatarUpload(ctx, request as $2.ApplyAvatarUploadRequest);
      case 'SetAvatar':
        return setAvatar(ctx, request as $2.SetAvatarRequest);
      case 'InspectSession':
        return inspectSession(ctx, request as $2.InspectSessionRequest);
      case 'ListActiveSessionDevices':
        return listActiveSessionDevices(
            ctx, request as $2.ActiveSessionDevicesRequest);
      case 'HandleDevicePresence':
        return handleDevicePresence(ctx, request as $1.DeliveryRequest);
      case 'ListDeviceRoutes':
        return listDeviceRoutes(ctx, request as $2.DeviceRoutesRequest);
      case 'RefreshSession':
        return refreshSession(ctx, request as $2.RefreshSessionRequest);
      case 'GetConversationPreferences':
        return getConversationPreferences(
            ctx, request as $2.GetConversationPreferencesRequest);
      case 'SetConversationPreferences':
        return setConversationPreferences(
            ctx, request as $2.SetConversationPreferencesRequest);
      case 'ListBlockedUsers':
        return listBlockedUsers(ctx, request as $2.ListBlockedUsersRequest);
      case 'GetChatPolicy':
        return getChatPolicy(ctx, request as $2.ChatPolicyRequest);
      case 'AdminGetUser':
        return adminGetUser(ctx, request as $2.AdminGetUserRequest);
      case 'AdminListUsers':
        return adminListUsers(ctx, request as $2.AdminListUsersRequest);
      case 'AdminUpdateUser':
        return adminUpdateUser(ctx, request as $2.AdminUpdateUserRequest);
      case 'AdminGenerateInvitationCodes':
        return adminGenerateInvitationCodes(
            ctx, request as $2.AdminGenerateInvitationCodesRequest);
      case 'AdminListInvitationCodes':
        return adminListInvitationCodes(
            ctx, request as $2.AdminListInvitationCodesRequest);
      case 'AdminDisableInvitationCode':
        return adminDisableInvitationCode(
            ctx, request as $2.AdminDisableInvitationCodeRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => userServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => userServiceBase$messageJson;
}
