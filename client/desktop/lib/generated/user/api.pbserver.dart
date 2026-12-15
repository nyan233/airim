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

import 'api.pb.dart' as $1;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class userServiceBase extends $pb.GeneratedService {
  $async.Future<$1.ProfileResponse> createBotAccount(
      $pb.ServerContext ctx, $1.CreateBotAccountRequest request);
  $async.Future<$1.AuthResponse> register(
      $pb.ServerContext ctx, $1.RegisterRequest request);
  $async.Future<$1.AuthResponse> login(
      $pb.ServerContext ctx, $1.LoginRequest request);
  $async.Future<$1.LogoutResponse> logout(
      $pb.ServerContext ctx, $1.LogoutRequest request);
  $async.Future<$1.SearchProfilesResponse> searchProfiles(
      $pb.ServerContext ctx, $1.SearchProfilesRequest request);
  $async.Future<$1.ContactQRResponse> issueContactQR(
      $pb.ServerContext ctx, $1.IssueContactQRRequest request);
  $async.Future<$1.ProfileResponse> resolveContactQR(
      $pb.ServerContext ctx, $1.ResolveContactQRRequest request);
  $async.Future<$1.AllowedPeersResponse> allowedPeers(
      $pb.ServerContext ctx, $1.AllowedPeersRequest request);
  $async.Future<$1.ProfileResponse> getProfile(
      $pb.ServerContext ctx, $1.GetProfileRequest request);
  $async.Future<$1.MyProfileResponse> getMyProfile(
      $pb.ServerContext ctx, $1.GetMyProfileRequest request);
  $async.Future<$1.ProfileResponse> updateProfile(
      $pb.ServerContext ctx, $1.UpdateProfileRequest request);
  $async.Future<$1.ApplyAvatarUploadResponse> applyAvatarUpload(
      $pb.ServerContext ctx, $1.ApplyAvatarUploadRequest request);
  $async.Future<$1.ProfileResponse> setAvatar(
      $pb.ServerContext ctx, $1.SetAvatarRequest request);
  $async.Future<$1.InspectSessionResponse> inspectSession(
      $pb.ServerContext ctx, $1.InspectSessionRequest request);
  $async.Future<$1.ActiveSessionDevicesResponse> listActiveSessionDevices(
      $pb.ServerContext ctx, $1.ActiveSessionDevicesRequest request);
  $async.Future<$1.AuthResponse> refreshSession(
      $pb.ServerContext ctx, $1.RefreshSessionRequest request);
  $async.Future<$1.PreferencesResponse> getConversationPreferences(
      $pb.ServerContext ctx, $1.GetConversationPreferencesRequest request);
  $async.Future<$1.PreferencesResponse> setConversationPreferences(
      $pb.ServerContext ctx, $1.SetConversationPreferencesRequest request);
  $async.Future<$1.BlockedUsersResponse> listBlockedUsers(
      $pb.ServerContext ctx, $1.ListBlockedUsersRequest request);
  $async.Future<$1.ChatPolicyResponse> getChatPolicy(
      $pb.ServerContext ctx, $1.ChatPolicyRequest request);
  $async.Future<$1.AdminUserResponse> adminGetUser(
      $pb.ServerContext ctx, $1.AdminGetUserRequest request);
  $async.Future<$1.AdminUsersResponse> adminListUsers(
      $pb.ServerContext ctx, $1.AdminListUsersRequest request);
  $async.Future<$1.AdminUserResponse> adminUpdateUser(
      $pb.ServerContext ctx, $1.AdminUpdateUserRequest request);
  $async.Future<$1.InvitationCodesResponse> adminGenerateInvitationCodes(
      $pb.ServerContext ctx, $1.AdminGenerateInvitationCodesRequest request);
  $async.Future<$1.InvitationCodesResponse> adminListInvitationCodes(
      $pb.ServerContext ctx, $1.AdminListInvitationCodesRequest request);
  $async.Future<$1.InvitationCodeResponse> adminDisableInvitationCode(
      $pb.ServerContext ctx, $1.AdminDisableInvitationCodeRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'CreateBotAccount':
        return $1.CreateBotAccountRequest();
      case 'Register':
        return $1.RegisterRequest();
      case 'Login':
        return $1.LoginRequest();
      case 'Logout':
        return $1.LogoutRequest();
      case 'SearchProfiles':
        return $1.SearchProfilesRequest();
      case 'IssueContactQR':
        return $1.IssueContactQRRequest();
      case 'ResolveContactQR':
        return $1.ResolveContactQRRequest();
      case 'AllowedPeers':
        return $1.AllowedPeersRequest();
      case 'GetProfile':
        return $1.GetProfileRequest();
      case 'GetMyProfile':
        return $1.GetMyProfileRequest();
      case 'UpdateProfile':
        return $1.UpdateProfileRequest();
      case 'ApplyAvatarUpload':
        return $1.ApplyAvatarUploadRequest();
      case 'SetAvatar':
        return $1.SetAvatarRequest();
      case 'InspectSession':
        return $1.InspectSessionRequest();
      case 'ListActiveSessionDevices':
        return $1.ActiveSessionDevicesRequest();
      case 'RefreshSession':
        return $1.RefreshSessionRequest();
      case 'GetConversationPreferences':
        return $1.GetConversationPreferencesRequest();
      case 'SetConversationPreferences':
        return $1.SetConversationPreferencesRequest();
      case 'ListBlockedUsers':
        return $1.ListBlockedUsersRequest();
      case 'GetChatPolicy':
        return $1.ChatPolicyRequest();
      case 'AdminGetUser':
        return $1.AdminGetUserRequest();
      case 'AdminListUsers':
        return $1.AdminListUsersRequest();
      case 'AdminUpdateUser':
        return $1.AdminUpdateUserRequest();
      case 'AdminGenerateInvitationCodes':
        return $1.AdminGenerateInvitationCodesRequest();
      case 'AdminListInvitationCodes':
        return $1.AdminListInvitationCodesRequest();
      case 'AdminDisableInvitationCode':
        return $1.AdminDisableInvitationCodeRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'CreateBotAccount':
        return createBotAccount(ctx, request as $1.CreateBotAccountRequest);
      case 'Register':
        return register(ctx, request as $1.RegisterRequest);
      case 'Login':
        return login(ctx, request as $1.LoginRequest);
      case 'Logout':
        return logout(ctx, request as $1.LogoutRequest);
      case 'SearchProfiles':
        return searchProfiles(ctx, request as $1.SearchProfilesRequest);
      case 'IssueContactQR':
        return issueContactQR(ctx, request as $1.IssueContactQRRequest);
      case 'ResolveContactQR':
        return resolveContactQR(ctx, request as $1.ResolveContactQRRequest);
      case 'AllowedPeers':
        return allowedPeers(ctx, request as $1.AllowedPeersRequest);
      case 'GetProfile':
        return getProfile(ctx, request as $1.GetProfileRequest);
      case 'GetMyProfile':
        return getMyProfile(ctx, request as $1.GetMyProfileRequest);
      case 'UpdateProfile':
        return updateProfile(ctx, request as $1.UpdateProfileRequest);
      case 'ApplyAvatarUpload':
        return applyAvatarUpload(ctx, request as $1.ApplyAvatarUploadRequest);
      case 'SetAvatar':
        return setAvatar(ctx, request as $1.SetAvatarRequest);
      case 'InspectSession':
        return inspectSession(ctx, request as $1.InspectSessionRequest);
      case 'ListActiveSessionDevices':
        return listActiveSessionDevices(
            ctx, request as $1.ActiveSessionDevicesRequest);
      case 'RefreshSession':
        return refreshSession(ctx, request as $1.RefreshSessionRequest);
      case 'GetConversationPreferences':
        return getConversationPreferences(
            ctx, request as $1.GetConversationPreferencesRequest);
      case 'SetConversationPreferences':
        return setConversationPreferences(
            ctx, request as $1.SetConversationPreferencesRequest);
      case 'ListBlockedUsers':
        return listBlockedUsers(ctx, request as $1.ListBlockedUsersRequest);
      case 'GetChatPolicy':
        return getChatPolicy(ctx, request as $1.ChatPolicyRequest);
      case 'AdminGetUser':
        return adminGetUser(ctx, request as $1.AdminGetUserRequest);
      case 'AdminListUsers':
        return adminListUsers(ctx, request as $1.AdminListUsersRequest);
      case 'AdminUpdateUser':
        return adminUpdateUser(ctx, request as $1.AdminUpdateUserRequest);
      case 'AdminGenerateInvitationCodes':
        return adminGenerateInvitationCodes(
            ctx, request as $1.AdminGenerateInvitationCodesRequest);
      case 'AdminListInvitationCodes':
        return adminListInvitationCodes(
            ctx, request as $1.AdminListInvitationCodesRequest);
      case 'AdminDisableInvitationCode':
        return adminDisableInvitationCode(
            ctx, request as $1.AdminDisableInvitationCodeRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => userServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => userServiceBase$messageJson;
}
