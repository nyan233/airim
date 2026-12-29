// Fields used by the console, in the wire format returned by the admin gateway.
export interface Account {
  id: number;
  account: string;
  root?: boolean;
  must_change_password?: boolean;
  disabled?: boolean;
}
export interface User {
  account: string;
  profile: { id: number; name: string };
  disabled?: boolean;
}
export interface PushTestDevice {
  device_id: string;
  platform?: string;
  last_seen_at_ms?: number;
  online?: boolean;
  permission?: boolean;
  fcm_available?: boolean;
  selectable?: boolean;
  reason?: string;
}
export interface PushTest {
  request_id: string;
  test_id: string;
  test_code: string;
  user_id: number;
  device_id: string;
  channel?: string;
  stage: string;
  created_at_ms: number;
  updated_at_ms?: number;
  expires_at_ms: number;
  detail?: string;
  event_id?: string;
  location?: { topic: string; partition?: number; offset?: number };
  attempts?: number;
  next_retry_at_ms?: number;
  last_error?: { source: string; code: number; message: string };
  fcm_requests?: number;
  fcm_result?: string;
}
export interface Role {
  role_id: string;
  name: string;
  version: number;
  permissions?: string[];
  builtin?: boolean;
  deleted?: boolean;
}
export interface RoleOption { id: string; name: string; label: string }
export interface AdminRow extends Account {
  role: (Partial<RoleOption> & { error?: string }) | null;
}
export interface Invitation {
  code: string;
  disabled?: boolean;
  used_by_user_id?: number;
  created_at: number;
  used_at?: number;
}
export interface RateLimit { rate_per_second: number; burst: number }
export interface GatewayRoute {
  route: string;
  kind: number;
  visibility: number;
  default_limit: RateLimit;
  effective_limit: RateLimit;
  overridden?: boolean;
  version?: number;
}
export interface SQLResult {
  database: string;
  columns?: string[];
  rows?: { cells: { value: string; is_null?: boolean }[] }[];
  truncated?: boolean;
  rows_affected?: number;
  last_insert_id?: string | number;
}
export interface ServiceInfo { name: string; ports: { kind: string; port: number }[] }
export interface ServiceNode { node_id: string; address: string }
export interface ServiceConfig { service: string; name: string; exists: boolean; json: string; version: number }
export interface Span {
  call_id: string;
  call_from_id: string;
  service: string;
  instance: string;
  from_service: string;
  rpc_method: string;
  http_method: string;
  http_path: string;
  http_status: number;
  status: string;
  error_source: string;
  error_code: number;
  start_time: string;
  offset_ms: number;
  duration_ms: number;
  parent_missing?: boolean;
  estimated_start?: boolean;
  aligned?: boolean;
}
export interface TraceSummary {
  request_id: string;
  last_seen: string;
  entry?: Span;
  span_count: number;
  error_count: number;
  root_count: number;
  matched_span?: Span;
}
export interface JobType {
  job_type: string;
  description: string;
  max_executors: number;
  example_params?: string;
}
export interface Job {
  job_key: string;
  job_type: string;
  cron_expr: string;
  time_zone: string;
  executor_count: number;
  timeout_seconds: number;
  params: string;
  enabled: boolean;
  archived?: boolean;
  version?: number;
  next_run_at_ms?: number;
  active_run_id?: string;
  last_run_id?: string;
  last_run_state?: string;
}
export interface Run {
  run_id: string;
  job: Job;
  trigger: string;
  state: string;
  succeeded: number;
  reason: string;
  missed_from_ms: number;
  missed_count: number;
  params: string;
  actor_id: number;
  operation_id: string;
  request_id: string;
  summary: string;
  scheduled_at_ms: number;
  created_at_ms: number;
  started_at_ms: number;
  finished_at_ms: number;
  duration_ms: number;
  resolved_by: number;
  resolution: string;
  resolved_at_ms: number;
  attempts: {
    state: string;
    request_id: string;
    executor_index: number;
    attempt: number;
    service: string;
    node_id: string;
    term: number;
    dispatched_at_ms: number;
    started_at_ms: number;
    finished_at_ms: number;
    duration_ms: number;
    result: string;
    error: { source: string; code: number; message: string };
  }[];
}
export interface StorageResponse { version: number; json: string }
interface SessionResponse { account: Account; session_token: string }
interface RoleBinding { role_id: string; version: number }
export interface RelayPolicy {
  enabled: boolean;
  credential_seconds: number;
  grants_per_minute: number;
  user_quota: number;
  total_quota: number;
  session_kbps: number;
  capacity_kbps: number;
}
export interface RelayNode {
  name: string;
  applied_version?: number;
  state: string;
  observed_at_ms: number;
  allocations?: number;
  rx_bytes_per_second?: number;
  tx_bytes_per_second?: number;
}
export interface RelayState {
  version?: number;
  policy: Partial<RelayPolicy>;
  configured?: boolean;
  active_calls?: number;
  direct_calls?: number;
  relayed_calls?: number;
  nodes?: RelayNode[];
}
export interface Responses {
  ManageCallRelay: { state: RelayState; can_write?: boolean };
  Login: SessionResponse;
  Logout: void;
  Me: { account: Account };
  ChangePassword: SessionResponse;
  CreateAccount: { account: Account };
  ListAccounts: { accounts: Account[]; next_after_id?: number };
  SetAccountDisabled: void;
  GetAccountRole: RoleBinding;
  SetAccountRole: RoleBinding;
  GetUser: { user: User };
  ListUsers: { users: User[]; next_after_id?: number };
  ListPushTestDevices: { devices?: PushTestDevice[]; next_after_device_id?: string; can_test?: boolean };
  SendPushTest: { test: PushTest };
  GetPushTest: { test: PushTest };
  UpdateUser: void;
  ListRoles: { roles: Role[]; next_after_role_id?: string };
  PutRole: void;
  DeleteRole: void;
  ListInvitationCodes: { invitations: Invitation[]; next_after_code?: string };
  GenerateInvitationCodes: { invitations: Invitation[] };
  DisableInvitationCode: void;
  ExecuteSQL: SQLResult;
  ListServices: { services: ServiceInfo[] };
  DiscoverService: { nodes: ServiceNode[] };
  GetNodeMetrics: { prometheus_text: string };
  GetPermissionStatus: { ready: boolean };
  GetMQTTStatus: { node: { ready: boolean; online_devices: number } };
  ListMQTTDevices: { devices: { device_id: string; node_id: string; online: boolean; status: number }[]; next_after_device_id?: string };
  ListMQTopics: { result: { topics: { name: string; partitions: number; mode: number; publish_paused: boolean }[]; next_page_token?: string } };
  GetMQTopicStats: { result: { partitions: Record<string, number>[]; stored_bytes: number } };
  GetServiceConfig: Pick<ServiceConfig, "json" | "version" | "exists">;
  PutServiceConfig: Pick<ServiceConfig, "json" | "version" | "exists">;
  ManageStorage: StorageResponse;
  ManageCronJobs: {
    can_run: boolean;
    can_write: boolean;
    result: { jobs?: Job[]; types?: JobType[]; runs?: Run[]; next_cursor?: string; run: Run; preview_ms: number[] };
  };
  ListGatewayRoutes: { routes: GatewayRoute[]; next_route?: string };
  UpdateGatewayRateLimit: void;
  ResetGatewayRateLimit: void;
  QueryLogs: { entries: { fields: Record<string, string> }[]; next_cursor?: string; truncated?: boolean };
  ListRequestTraces: { traces: TraceSummary[]; next_cursor?: string; truncated?: boolean };
  QueryRequestTrace: { spans: Span[]; skipped?: number; truncated?: boolean };
}
