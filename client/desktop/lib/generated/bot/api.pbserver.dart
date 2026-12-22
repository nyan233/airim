// This is a generated file - do not edit.
//
// Generated from bot/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import '../infra/mq/api.pb.dart' as $3;
import '../media/api.pb.dart' as $1;
import 'api.pb.dart' as $4;
import 'api.pbjson.dart';

export 'api.pb.dart';

abstract class botServiceBase extends $pb.GeneratedService {
  $async.Future<$4.AdminResponse> adminCreateMerchant(
      $pb.ServerContext ctx, $4.AdminRequest request);
  $async.Future<$4.AdminResponse> adminSetMerchantStatus(
      $pb.ServerContext ctx, $4.AdminRequest request);
  $async.Future<$4.AdminResponse> adminBanBot(
      $pb.ServerContext ctx, $4.AdminRequest request);
  $async.Future<$4.DeliveriesResponse> adminListDeliveries(
      $pb.ServerContext ctx, $4.AdminRequest request);
  $async.Future<$4.DeliveriesResponse> adminRetryDelivery(
      $pb.ServerContext ctx, $4.AdminRequest request);
  $async.Future<$4.CredentialResponse> merchantLogin(
      $pb.ServerContext ctx, $4.MerchantLoginRequest request);
  $async.Future<$4.CredentialResponse> merchantLogout(
      $pb.ServerContext ctx, $4.SessionRequest request);
  $async.Future<$4.CredentialResponse> inspectCredential(
      $pb.ServerContext ctx, $4.SessionRequest request);
  $async.Future<$4.BotResponse> createBot(
      $pb.ServerContext ctx, $4.CreateBotRequest request);
  $async.Future<$4.BotResponse> updateBot(
      $pb.ServerContext ctx, $4.UpdateBotRequest request);
  $async.Future<$4.BotResponse> setListing(
      $pb.ServerContext ctx, $4.ListingRequest request);
  $async.Future<$4.BotResponse> rotateToken(
      $pb.ServerContext ctx, $4.ManageRequest request);
  $async.Future<$4.InvitationResponse> createInvitation(
      $pb.ServerContext ctx, $4.InviteRequest request);
  $async.Future<$4.InvitationResponse> disableInvitation(
      $pb.ServerContext ctx, $4.InviteRequest request);
  $async.Future<$4.BotsResponse> listOwnedBots(
      $pb.ServerContext ctx, $4.SessionRequest request);
  $async.Future<$4.BotsResponse> listMarket(
      $pb.ServerContext ctx, $4.MarketRequest request);
  $async.Future<$4.BotResponse> getBot(
      $pb.ServerContext ctx, $4.ManageRequest request);
  $async.Future<$4.BotResponse> previewInvitation(
      $pb.ServerContext ctx, $4.InstallRequest request);
  $async.Future<$4.InstallationResponse> installBot(
      $pb.ServerContext ctx, $4.InstallRequest request);
  $async.Future<$4.InstallationResponse> updatePermissions(
      $pb.ServerContext ctx, $4.InstallRequest request);
  $async.Future<$4.InstallationResponse> removeBot(
      $pb.ServerContext ctx, $4.InstallRequest request);
  $async.Future<$4.InstallationsResponse> listInstallations(
      $pb.ServerContext ctx, $4.InstallRequest request);
  $async.Future<$4.InstallationsResponse> listMyInstallations(
      $pb.ServerContext ctx, $4.SessionRequest request);
  $async.Future<$4.UploadResponse> beginUpload(
      $pb.ServerContext ctx, $1.BeginUploadRequest request);
  $async.Future<$4.UploadResponse> uploadChunk(
      $pb.ServerContext ctx, $1.UploadChunkRequest request);
  $async.Future<$4.UploadResponse> completeUpload(
      $pb.ServerContext ctx, $1.CompleteUploadRequest request);
  $async.Future<$4.SentResponse> sendMessage(
      $pb.ServerContext ctx, $4.SendRequest request);
  $async.Future<$4.SentResponse> startStream(
      $pb.ServerContext ctx, $4.SendRequest request);
  $async.Future<$4.SentResponse> appendStream(
      $pb.ServerContext ctx, $4.AppendRequest request);
  $async.Future<$4.SentResponse> finishStream(
      $pb.ServerContext ctx, $4.FinishRequest request);
  $async.Future<$4.MenuResponse> setCommands(
      $pb.ServerContext ctx, $4.MenuRequest request);
  $async.Future<$4.MenuResponse> setMenu(
      $pb.ServerContext ctx, $4.MenuRequest request);
  $async.Future<$4.MenuResponse> getCommands(
      $pb.ServerContext ctx, $4.SessionRequest request);
  $async.Future<$4.MenuResponse> getMenu(
      $pb.ServerContext ctx, $4.SessionRequest request);
  $async.Future<$4.MenuResponse> deleteCommands(
      $pb.ServerContext ctx, $4.SessionRequest request);
  $async.Future<$4.MenuResponse> deleteMenu(
      $pb.ServerContext ctx, $4.SessionRequest request);
  $async.Future<$4.MenuResponse> getInteractions(
      $pb.ServerContext ctx, $4.InteractionRequest request);
  $async.Future<$4.InteractionResponse> invokeCommand(
      $pb.ServerContext ctx, $4.InteractionRequest request);
  $async.Future<$4.InteractionResponse> invokeCallback(
      $pb.ServerContext ctx, $4.InteractionRequest request);
  $async.Future<$4.DeliveriesResponse> listDeliveries(
      $pb.ServerContext ctx, $4.ManageRequest request);
  $async.Future<$4.PublishMessageResponse> publishMessage(
      $pb.ServerContext ctx, $4.PublishMessageRequest request);
  $async.Future<$3.DeliveryResponse> handleWebhook(
      $pb.ServerContext ctx, $3.DeliveryRequest request);

  $pb.GeneratedMessage createRequest($core.String methodName) {
    switch (methodName) {
      case 'AdminCreateMerchant':
        return $4.AdminRequest();
      case 'AdminSetMerchantStatus':
        return $4.AdminRequest();
      case 'AdminBanBot':
        return $4.AdminRequest();
      case 'AdminListDeliveries':
        return $4.AdminRequest();
      case 'AdminRetryDelivery':
        return $4.AdminRequest();
      case 'MerchantLogin':
        return $4.MerchantLoginRequest();
      case 'MerchantLogout':
        return $4.SessionRequest();
      case 'InspectCredential':
        return $4.SessionRequest();
      case 'CreateBot':
        return $4.CreateBotRequest();
      case 'UpdateBot':
        return $4.UpdateBotRequest();
      case 'SetListing':
        return $4.ListingRequest();
      case 'RotateToken':
        return $4.ManageRequest();
      case 'CreateInvitation':
        return $4.InviteRequest();
      case 'DisableInvitation':
        return $4.InviteRequest();
      case 'ListOwnedBots':
        return $4.SessionRequest();
      case 'ListMarket':
        return $4.MarketRequest();
      case 'GetBot':
        return $4.ManageRequest();
      case 'PreviewInvitation':
        return $4.InstallRequest();
      case 'InstallBot':
        return $4.InstallRequest();
      case 'UpdatePermissions':
        return $4.InstallRequest();
      case 'RemoveBot':
        return $4.InstallRequest();
      case 'ListInstallations':
        return $4.InstallRequest();
      case 'ListMyInstallations':
        return $4.SessionRequest();
      case 'BeginUpload':
        return $1.BeginUploadRequest();
      case 'UploadChunk':
        return $1.UploadChunkRequest();
      case 'CompleteUpload':
        return $1.CompleteUploadRequest();
      case 'SendMessage':
        return $4.SendRequest();
      case 'StartStream':
        return $4.SendRequest();
      case 'AppendStream':
        return $4.AppendRequest();
      case 'FinishStream':
        return $4.FinishRequest();
      case 'SetCommands':
        return $4.MenuRequest();
      case 'SetMenu':
        return $4.MenuRequest();
      case 'GetCommands':
        return $4.SessionRequest();
      case 'GetMenu':
        return $4.SessionRequest();
      case 'DeleteCommands':
        return $4.SessionRequest();
      case 'DeleteMenu':
        return $4.SessionRequest();
      case 'GetInteractions':
        return $4.InteractionRequest();
      case 'InvokeCommand':
        return $4.InteractionRequest();
      case 'InvokeCallback':
        return $4.InteractionRequest();
      case 'ListDeliveries':
        return $4.ManageRequest();
      case 'PublishMessage':
        return $4.PublishMessageRequest();
      case 'HandleWebhook':
        return $3.DeliveryRequest();
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $async.Future<$pb.GeneratedMessage> handleCall($pb.ServerContext ctx,
      $core.String methodName, $pb.GeneratedMessage request) {
    switch (methodName) {
      case 'AdminCreateMerchant':
        return adminCreateMerchant(ctx, request as $4.AdminRequest);
      case 'AdminSetMerchantStatus':
        return adminSetMerchantStatus(ctx, request as $4.AdminRequest);
      case 'AdminBanBot':
        return adminBanBot(ctx, request as $4.AdminRequest);
      case 'AdminListDeliveries':
        return adminListDeliveries(ctx, request as $4.AdminRequest);
      case 'AdminRetryDelivery':
        return adminRetryDelivery(ctx, request as $4.AdminRequest);
      case 'MerchantLogin':
        return merchantLogin(ctx, request as $4.MerchantLoginRequest);
      case 'MerchantLogout':
        return merchantLogout(ctx, request as $4.SessionRequest);
      case 'InspectCredential':
        return inspectCredential(ctx, request as $4.SessionRequest);
      case 'CreateBot':
        return createBot(ctx, request as $4.CreateBotRequest);
      case 'UpdateBot':
        return updateBot(ctx, request as $4.UpdateBotRequest);
      case 'SetListing':
        return setListing(ctx, request as $4.ListingRequest);
      case 'RotateToken':
        return rotateToken(ctx, request as $4.ManageRequest);
      case 'CreateInvitation':
        return createInvitation(ctx, request as $4.InviteRequest);
      case 'DisableInvitation':
        return disableInvitation(ctx, request as $4.InviteRequest);
      case 'ListOwnedBots':
        return listOwnedBots(ctx, request as $4.SessionRequest);
      case 'ListMarket':
        return listMarket(ctx, request as $4.MarketRequest);
      case 'GetBot':
        return getBot(ctx, request as $4.ManageRequest);
      case 'PreviewInvitation':
        return previewInvitation(ctx, request as $4.InstallRequest);
      case 'InstallBot':
        return installBot(ctx, request as $4.InstallRequest);
      case 'UpdatePermissions':
        return updatePermissions(ctx, request as $4.InstallRequest);
      case 'RemoveBot':
        return removeBot(ctx, request as $4.InstallRequest);
      case 'ListInstallations':
        return listInstallations(ctx, request as $4.InstallRequest);
      case 'ListMyInstallations':
        return listMyInstallations(ctx, request as $4.SessionRequest);
      case 'BeginUpload':
        return beginUpload(ctx, request as $1.BeginUploadRequest);
      case 'UploadChunk':
        return uploadChunk(ctx, request as $1.UploadChunkRequest);
      case 'CompleteUpload':
        return completeUpload(ctx, request as $1.CompleteUploadRequest);
      case 'SendMessage':
        return sendMessage(ctx, request as $4.SendRequest);
      case 'StartStream':
        return startStream(ctx, request as $4.SendRequest);
      case 'AppendStream':
        return appendStream(ctx, request as $4.AppendRequest);
      case 'FinishStream':
        return finishStream(ctx, request as $4.FinishRequest);
      case 'SetCommands':
        return setCommands(ctx, request as $4.MenuRequest);
      case 'SetMenu':
        return setMenu(ctx, request as $4.MenuRequest);
      case 'GetCommands':
        return getCommands(ctx, request as $4.SessionRequest);
      case 'GetMenu':
        return getMenu(ctx, request as $4.SessionRequest);
      case 'DeleteCommands':
        return deleteCommands(ctx, request as $4.SessionRequest);
      case 'DeleteMenu':
        return deleteMenu(ctx, request as $4.SessionRequest);
      case 'GetInteractions':
        return getInteractions(ctx, request as $4.InteractionRequest);
      case 'InvokeCommand':
        return invokeCommand(ctx, request as $4.InteractionRequest);
      case 'InvokeCallback':
        return invokeCallback(ctx, request as $4.InteractionRequest);
      case 'ListDeliveries':
        return listDeliveries(ctx, request as $4.ManageRequest);
      case 'PublishMessage':
        return publishMessage(ctx, request as $4.PublishMessageRequest);
      case 'HandleWebhook':
        return handleWebhook(ctx, request as $3.DeliveryRequest);
      default:
        throw $core.ArgumentError('Unknown method: $methodName');
    }
  }

  $core.Map<$core.String, $core.dynamic> get $json => botServiceBase$json;
  $core.Map<$core.String, $core.Map<$core.String, $core.dynamic>>
      get $messageJson => botServiceBase$messageJson;
}
