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

import 'api.pb.dart' as $0;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class userServiceBase extends $pb.GeneratedService {
  $async.Future<$0.AuthResponse> register(
      $pb.ServerContext ctx, $0.RegisterRequest request);
  $async.Future<$0.AuthResponse> login(
      $pb.ServerContext ctx, $0.LoginRequest request);
  $async.Future<$0.LogoutResponse> logout(
      $pb.ServerContext ctx, $0.LogoutRequest request);
  $async.Future<$0.SearchProfilesResponse> searchProfiles(
      $pb.ServerContext ctx, $0.SearchProfilesRequest request);
  $async.Future<$0.ContactQRResponse> issueContactQR(
      $pb.ServerContext ctx, $0.IssueContactQRRequest request);
  $async.Future<$0.ProfileResponse> resolveContactQR(
      $pb.ServerContext ctx, $0.ResolveContactQRRequest request);
  $async.Future<$0.AllowedPeersResponse> allowedPeers(
      $pb.ServerContext ctx, $0.AllowedPeersRequest request);
  $async.Future<$0.ProfileResponse> getProfile(
      $pb.ServerContext ctx, $0.GetProfileRequest request);
  $async.Future<$0.MyProfileResponse> getMyProfile(
      $pb.ServerContext ctx, $0.GetMyProfileRequest request);
  $async.Future<$0.ProfileResponse> updateProfile(
      $pb.ServerContext ctx, $0.UpdateProfileRequest request);
  $async.Future<$0.ApplyAvatarUploadResponse> applyAvatarUpload(
      $pb.ServerContext ctx, $0.ApplyAvatarUploadRequest request);
  $async.Future<$0.ProfileResponse> setAvatar(
      $pb.ServerContext ctx, $0.SetAvatarRequest request);
  $async.Future<$0.InspectSessionResponse> inspectSession(
      $pb.ServerContext ctx, $0.InspectSessionRequest request);
  $async.Future<$0.ActiveSessionDevicesResponse> listActiveSessionDevices(
      $pb.ServerContext ctx, $0.ActiveSessionDevicesRequest request);
  $async.Future<$0.AuthResponse> refreshSession(
      $pb.ServerContext ctx, $0.RefreshSessionRequest request);
  $async.Future<$0.PreferencesResponse> getConversationPreferences(
      $pb.ServerContext ctx, $0.GetConversationPreferencesRequest request);
  $async.Future<$0.PreferencesResponse> setConversationPreferences(
      $pb.ServerContext ctx, $0.SetConversationPreferencesRequest request);
  $async.Future<$0.BlockedUsersResponse> listBlockedUsers(
      $pb.ServerContext ctx, $0.ListBlockedUsersRequest request);
  $async.Future<$0.ChatPolicyResponse> getChatPolicy(
      $pb.ServerContext ctx, $0.ChatPolicyRequest request);
  $async.Future<$0.AdminUserResponse> adminGetUser(
      $pb.ServerContext ctx, $0.AdminGetUserRequest request);
  $async.Future<$0.AdminUsersResponse> adminListUsers(
      $pb.ServerContext ctx, $0.AdminListUsersRequest request);
  $async.Future<$0.AdminUserResponse> adminUpdateUser(
      $pb.ServerContext ctx, $0.AdminUpdateUserRequest request);
  $async.Future<$0.InvitationCodesResponse> adminGenerateInvitationCodes(
      $pb.ServerContext ctx, $0.AdminGenerateInvitationCodesRequest request);
  $async.Future<$0.InvitationCodesResponse> adminListInvitationCodes(
      $pb.ServerContext ctx, $0.AdminListInvitationCodesRequest request);
  $async.Future<$0.InvitationCodeResponse> adminDisableInvitationCode(
      $pb.ServerContext ctx, $0.AdminDisableInvitationCodeRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'Register':
        return $0.RegisterRequest();
      case 'Login':
        return $0.LoginRequest();
      case 'Logout':
        return $0.LogoutRequest();
      case 'SearchProfiles':
        return $0.SearchProfilesRequest();
      case 'IssueContactQR':
        return $0.IssueContactQRRequest();
      case 'ResolveContactQR':
        return $0.ResolveContactQRRequest();
      case 'AllowedPeers':
        return $0.AllowedPeersRequest();
      case 'GetProfile':
        return $0.GetProfileRequest();
      case 'GetMyProfile':
        return $0.GetMyProfileRequest();
      case 'UpdateProfile':
        return $0.UpdateProfileRequest();
      case 'ApplyAvatarUpload':
        return $0.ApplyAvatarUploadRequest();
      case 'SetAvatar':
        return $0.SetAvatarRequest();
      case 'InspectSession':
        return $0.InspectSessionRequest();
      case 'ListActiveSessionDevices':
        return $0.ActiveSessionDevicesRequest();
      case 'RefreshSession':
        return $0.RefreshSessionRequest();
      case 'GetConversationPreferences':
        return $0.GetConversationPreferencesRequest();
      case 'SetConversationPreferences':
        return $0.SetConversationPreferencesRequest();
      case 'ListBlockedUsers':
        return $0.ListBlockedUsersRequest();
      case 'GetChatPolicy':
        return $0.ChatPolicyRequest();
      case 'AdminGetUser':
        return $0.AdminGetUserRequest();
      case 'AdminListUsers':
        return $0.AdminListUsersRequest();
      case 'AdminUpdateUser':
        return $0.AdminUpdateUserRequest();
      case 'AdminGenerateInvitationCodes':
        return $0.AdminGenerateInvitationCodesRequest();
      case 'AdminListInvitationCodes':
        return $0.AdminListInvitationCodesRequest();
      case 'AdminDisableInvitationCode':
        return $0.AdminDisableInvitationCodeRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'Register':
        return register(ctx, request as $0.RegisterRequest);
      case 'Login':
        return login(ctx, request as $0.LoginRequest);
      case 'Logout':
        return logout(ctx, request as $0.LogoutRequest);
      case 'SearchProfiles':
        return searchProfiles(ctx, request as $0.SearchProfilesRequest);
      case 'IssueContactQR':
        return issueContactQR(ctx, request as $0.IssueContactQRRequest);
      case 'ResolveContactQR':
        return resolveContactQR(ctx, request as $0.ResolveContactQRRequest);
      case 'AllowedPeers':
        return allowedPeers(ctx, request as $0.AllowedPeersRequest);
      case 'GetProfile':
        return getProfile(ctx, request as $0.GetProfileRequest);
      case 'GetMyProfile':
        return getMyProfile(ctx, request as $0.GetMyProfileRequest);
      case 'UpdateProfile':
        return updateProfile(ctx, request as $0.UpdateProfileRequest);
      case 'ApplyAvatarUpload':
        return applyAvatarUpload(ctx, request as $0.ApplyAvatarUploadRequest);
      case 'SetAvatar':
        return setAvatar(ctx, request as $0.SetAvatarRequest);
      case 'InspectSession':
        return inspectSession(ctx, request as $0.InspectSessionRequest);
      case 'ListActiveSessionDevices':
        return listActiveSessionDevices(
            ctx, request as $0.ActiveSessionDevicesRequest);
      case 'RefreshSession':
        return refreshSession(ctx, request as $0.RefreshSessionRequest);
      case 'GetConversationPreferences':
        return getConversationPreferences(
            ctx, request as $0.GetConversationPreferencesRequest);
      case 'SetConversationPreferences':
        return setConversationPreferences(
            ctx, request as $0.SetConversationPreferencesRequest);
      case 'ListBlockedUsers':
        return listBlockedUsers(ctx, request as $0.ListBlockedUsersRequest);
      case 'GetChatPolicy':
        return getChatPolicy(ctx, request as $0.ChatPolicyRequest);
      case 'AdminGetUser':
        return adminGetUser(ctx, request as $0.AdminGetUserRequest);
      case 'AdminListUsers':
        return adminListUsers(ctx, request as $0.AdminListUsersRequest);
      case 'AdminUpdateUser':
        return adminUpdateUser(ctx, request as $0.AdminUpdateUserRequest);
      case 'AdminGenerateInvitationCodes':
        return adminGenerateInvitationCodes(
            ctx, request as $0.AdminGenerateInvitationCodesRequest);
      case 'AdminListInvitationCodes':
        return adminListInvitationCodes(
            ctx, request as $0.AdminListInvitationCodesRequest);
      case 'AdminDisableInvitationCode':
        return adminDisableInvitationCode(
            ctx, request as $0.AdminDisableInvitationCodeRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => userServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => userServiceBase$messageJson;
}
