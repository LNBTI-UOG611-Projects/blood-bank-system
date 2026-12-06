SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--


--
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA public IS 'standard public schema';


--
-- Name: audit_events_append_only(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.audit_events_append_only() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'audit_events is append-only';
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: audit_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_events (
    id bigint NOT NULL,
    actor_id bigint,
    actor_role character varying,
    institution_id bigint,
    action character varying NOT NULL,
    auditable_type character varying,
    auditable_id bigint,
    outcome character varying DEFAULT 'success'::character varying NOT NULL,
    reason text,
    changeset jsonb DEFAULT '{}'::jsonb NOT NULL,
    correlation_id character varying,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: audit_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_events_id_seq OWNED BY public.audit_events.id;


--
-- Name: blood_units; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blood_units (
    id bigint NOT NULL,
    unit_code character varying NOT NULL,
    blood_bank_id bigint NOT NULL,
    donation_id bigint NOT NULL,
    screening_event_id bigint,
    rule_set_id bigint,
    blood_group character varying NOT NULL,
    component character varying NOT NULL,
    volume_ml integer NOT NULL,
    collected_at timestamp(6) without time zone NOT NULL,
    expires_at timestamp(6) without time zone,
    location character varying NOT NULL,
    state character varying DEFAULT 'PendingScreening'::character varying NOT NULL,
    state_reason text,
    created_by_id bigint NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT units_blood_group_check CHECK (((blood_group)::text = ANY ((ARRAY['A+'::character varying, 'A-'::character varying, 'B+'::character varying, 'B-'::character varying, 'AB+'::character varying, 'AB-'::character varying, 'O+'::character varying, 'O-'::character varying])::text[]))),
    CONSTRAINT units_expiry_after_collection CHECK (((expires_at IS NULL) OR (expires_at > collected_at))),
    CONSTRAINT units_state_check CHECK (((state)::text = ANY ((ARRAY['PendingScreening'::character varying, 'Available'::character varying, 'Reserved'::character varying, 'Issued'::character varying, 'Quarantined'::character varying, 'Discarded'::character varying, 'Expired'::character varying, 'InTransit'::character varying])::text[]))),
    CONSTRAINT units_volume_positive CHECK ((volume_ml > 0))
);


--
-- Name: blood_units_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.blood_units_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: blood_units_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.blood_units_id_seq OWNED BY public.blood_units.id;


--
-- Name: camp_registrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.camp_registrations (
    id bigint NOT NULL,
    camp_id bigint NOT NULL,
    donor_id bigint NOT NULL,
    status character varying DEFAULT 'Registered'::character varying NOT NULL,
    attended_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: camp_registrations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.camp_registrations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: camp_registrations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.camp_registrations_id_seq OWNED BY public.camp_registrations.id;


--
-- Name: campaign_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.campaign_messages (
    id bigint NOT NULL,
    campaign_id bigint NOT NULL,
    donor_id bigint NOT NULL,
    state character varying DEFAULT 'Queued'::character varying NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    last_attempt_at timestamp(6) without time zone,
    suppression_reason character varying,
    response character varying,
    responded_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT messages_state_check CHECK (((state)::text = ANY ((ARRAY['Queued'::character varying, 'Suppressed'::character varying, 'Failed'::character varying, 'SimulatedDelivered'::character varying, 'Replied'::character varying])::text[])))
);


--
-- Name: campaign_messages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.campaign_messages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: campaign_messages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.campaign_messages_id_seq OWNED BY public.campaign_messages.id;


--
-- Name: campaigns; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.campaigns (
    id bigint NOT NULL,
    blood_bank_id bigint NOT NULL,
    kind character varying DEFAULT 'callup'::character varying NOT NULL,
    name character varying NOT NULL,
    camp_id bigint,
    rule_set_id bigint,
    blood_group_filter character varying,
    template text NOT NULL,
    status character varying DEFAULT 'Draft'::character varying NOT NULL,
    created_by_id bigint NOT NULL,
    confirmed_by_id bigint,
    confirmed_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: campaigns_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.campaigns_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: campaigns_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.campaigns_id_seq OWNED BY public.campaigns.id;


--
-- Name: camps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.camps (
    id bigint NOT NULL,
    blood_bank_id bigint NOT NULL,
    name character varying NOT NULL,
    starts_at timestamp(6) without time zone NOT NULL,
    ends_at timestamp(6) without time zone NOT NULL,
    location character varying NOT NULL,
    organizer_contact character varying,
    capacity integer,
    status character varying DEFAULT 'Draft'::character varying NOT NULL,
    rejection_reason text,
    cancellation_reason text,
    outcome_notes text,
    attended_count integer,
    units_collected integer,
    created_by_id bigint NOT NULL,
    approved_by_id bigint,
    approved_at timestamp(6) without time zone,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT camps_capacity_check CHECK (((capacity IS NULL) OR (capacity > 0))),
    CONSTRAINT camps_schedule_check CHECK ((ends_at > starts_at)),
    CONSTRAINT camps_status_check CHECK (((status)::text = ANY ((ARRAY['Draft'::character varying, 'PendingApproval'::character varying, 'Published'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);


--
-- Name: camps_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.camps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: camps_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.camps_id_seq OWNED BY public.camps.id;


--
-- Name: deferrals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deferrals (
    id bigint NOT NULL,
    donor_id bigint NOT NULL,
    code character varying NOT NULL,
    starts_on date NOT NULL,
    ends_on date,
    recorded_by_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: deferrals_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.deferrals_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: deferrals_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.deferrals_id_seq OWNED BY public.deferrals.id;


--
-- Name: donations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.donations (
    id bigint NOT NULL,
    blood_bank_id bigint NOT NULL,
    donor_id bigint NOT NULL,
    camp_id bigint,
    collected_at timestamp(6) without time zone NOT NULL,
    completion_state character varying DEFAULT 'Completed'::character varying NOT NULL,
    recorded_by_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: donations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.donations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: donations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.donations_id_seq OWNED BY public.donations.id;


--
-- Name: donors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.donors (
    id bigint NOT NULL,
    user_id bigint,
    home_bank_id bigint,
    display_name character varying NOT NULL,
    blood_group character varying,
    phone character varying,
    email character varying,
    district character varying,
    communication_preference character varying DEFAULT 'sms'::character varying NOT NULL,
    consent_source character varying,
    consent_recorded_at timestamp(6) without time zone,
    do_not_contact boolean DEFAULT false NOT NULL,
    callup_suppressed boolean DEFAULT false NOT NULL,
    synthetic boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT donors_blood_group_check CHECK (((blood_group IS NULL) OR ((blood_group)::text = ANY ((ARRAY['A+'::character varying, 'A-'::character varying, 'B+'::character varying, 'B-'::character varying, 'AB+'::character varying, 'AB-'::character varying, 'O+'::character varying, 'O-'::character varying])::text[])))),
    CONSTRAINT donors_pref_check CHECK (((communication_preference)::text = ANY ((ARRAY['sms'::character varying, 'none'::character varying])::text[])))
);


--
-- Name: donors_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.donors_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: donors_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.donors_id_seq OWNED BY public.donors.id;


--
-- Name: hospital_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.hospital_requests (
    id bigint NOT NULL,
    hospital_id bigint NOT NULL,
    blood_bank_id bigint NOT NULL,
    requester_id bigint NOT NULL,
    blood_group character varying NOT NULL,
    component character varying NOT NULL,
    quantity_requested integer NOT NULL,
    quantity_issued integer DEFAULT 0 NOT NULL,
    urgency character varying NOT NULL,
    state character varying DEFAULT 'Submitted'::character varying NOT NULL,
    submitted_at timestamp(6) without time zone NOT NULL,
    tier_entered_at timestamp(6) without time zone NOT NULL,
    reference_code character varying,
    note text,
    decision_reason text,
    idempotency_key character varying,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT requests_issued_bounds CHECK (((quantity_issued >= 0) AND (quantity_issued <= quantity_requested))),
    CONSTRAINT requests_qty_positive CHECK ((quantity_requested > 0)),
    CONSTRAINT requests_state_check CHECK (((state)::text = ANY ((ARRAY['Submitted'::character varying, 'UnderReview'::character varying, 'WaitingForStock'::character varying, 'PartiallyReserved'::character varying, 'Reserved'::character varying, 'PartiallyIssued'::character varying, 'Fulfilled'::character varying, 'Rejected'::character varying, 'CancellationRequested'::character varying, 'Cancelled'::character varying, 'ClosedPartiallyFulfilled'::character varying])::text[]))),
    CONSTRAINT requests_urgency_check CHECK (((urgency)::text = ANY ((ARRAY['High'::character varying, 'Standard'::character varying])::text[])))
);


--
-- Name: hospital_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.hospital_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: hospital_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.hospital_requests_id_seq OWNED BY public.hospital_requests.id;


--
-- Name: institutions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.institutions (
    id bigint NOT NULL,
    kind character varying NOT NULL,
    name character varying NOT NULL,
    district character varying,
    active boolean DEFAULT true NOT NULL,
    synthetic boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT institutions_kind_check CHECK (((kind)::text = ANY ((ARRAY['blood_bank'::character varying, 'hospital'::character varying])::text[])))
);


--
-- Name: institutions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.institutions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: institutions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.institutions_id_seq OWNED BY public.institutions.id;


--
-- Name: issues; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.issues (
    id bigint NOT NULL,
    hospital_request_id bigint NOT NULL,
    blood_unit_id bigint NOT NULL,
    reservation_id bigint NOT NULL,
    initiated_by_id bigint NOT NULL,
    confirmed_by_id bigint,
    state character varying DEFAULT 'PendingConfirmation'::character varying NOT NULL,
    confirmed_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT issues_state_check CHECK (((state)::text = ANY ((ARRAY['PendingConfirmation'::character varying, 'Confirmed'::character varying, 'Abandoned'::character varying])::text[]))),
    CONSTRAINT issues_two_person_check CHECK (((confirmed_by_id IS NULL) OR (confirmed_by_id <> initiated_by_id)))
);


--
-- Name: issues_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.issues_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: issues_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.issues_id_seq OWNED BY public.issues.id;


--
-- Name: reservations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reservations (
    id bigint NOT NULL,
    hospital_request_id bigint NOT NULL,
    blood_unit_id bigint NOT NULL,
    state character varying DEFAULT 'Active'::character varying NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    created_by_id bigint NOT NULL,
    released_by_id bigint,
    release_reason text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT reservations_state_check CHECK (((state)::text = ANY ((ARRAY['Active'::character varying, 'Issued'::character varying, 'Cancelled'::character varying, 'Expired'::character varying])::text[])))
);


--
-- Name: reservations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.reservations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: reservations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.reservations_id_seq OWNED BY public.reservations.id;


--
-- Name: rule_sets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rule_sets (
    id bigint NOT NULL,
    version character varying NOT NULL,
    label character varying NOT NULL,
    source character varying DEFAULT 'Synthetic prototype fixture — not clinical policy'::character varying NOT NULL,
    "values" jsonb DEFAULT '{}'::jsonb NOT NULL,
    active boolean DEFAULT false NOT NULL,
    activated_by_id bigint,
    activated_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: rule_sets_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rule_sets_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rule_sets_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rule_sets_id_seq OWNED BY public.rule_sets.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: screening_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.screening_events (
    id bigint NOT NULL,
    donation_id bigint NOT NULL,
    status character varying NOT NULL,
    scenario_reference character varying NOT NULL,
    correction_reason text,
    recorded_by_id bigint NOT NULL,
    recorded_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT screening_status_check CHECK (((status)::text = ANY ((ARRAY['Pending'::character varying, 'Passed'::character varying, 'Failed'::character varying])::text[])))
);


--
-- Name: screening_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.screening_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: screening_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.screening_events_id_seq OWNED BY public.screening_events.id;


--
-- Name: service_links; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.service_links (
    id bigint NOT NULL,
    blood_bank_id bigint NOT NULL,
    hospital_id bigint NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: service_links_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.service_links_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: service_links_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.service_links_id_seq OWNED BY public.service_links.id;


--
-- Name: sponsors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sponsors (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    kind character varying DEFAULT 'organisation'::character varying NOT NULL,
    display_name character varying NOT NULL,
    contact_phone character varying,
    contact_email character varying,
    active boolean DEFAULT true NOT NULL,
    synthetic boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: sponsors_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sponsors_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sponsors_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sponsors_id_seq OWNED BY public.sponsors.id;


--
-- Name: sponsorship_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sponsorship_offers (
    id bigint NOT NULL,
    sponsor_id bigint NOT NULL,
    camp_id bigint NOT NULL,
    description text NOT NULL,
    quantity_detail character varying,
    delivery_detail character varying,
    status character varying DEFAULT 'Proposed'::character varying NOT NULL,
    decision_reason text,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT offers_status_check CHECK (((status)::text = ANY ((ARRAY['Proposed'::character varying, 'Accepted'::character varying, 'Declined'::character varying, 'Withdrawn'::character varying, 'Fulfilled'::character varying])::text[])))
);


--
-- Name: sponsorship_offers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sponsorship_offers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sponsorship_offers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sponsorship_offers_id_seq OWNED BY public.sponsorship_offers.id;


--
-- Name: state_transitions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.state_transitions (
    id bigint NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    from_state character varying,
    to_state character varying NOT NULL,
    actor_id bigint,
    reason text,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: state_transitions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.state_transitions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: state_transitions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.state_transitions_id_seq OWNED BY public.state_transitions.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    email character varying NOT NULL,
    password_digest character varying NOT NULL,
    full_name character varying NOT NULL,
    role character varying NOT NULL,
    institution_id bigint,
    active boolean DEFAULT true NOT NULL,
    disabled_at timestamp(6) without time zone,
    session_version integer DEFAULT 0 NOT NULL,
    reset_token_digest character varying,
    reset_sent_at timestamp(6) without time zone,
    synthetic boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT users_role_check CHECK (((role)::text = ANY ((ARRAY['donor'::character varying, 'sponsor'::character varying, 'hospital_requester'::character varying, 'medical_officer'::character varying, 'technician'::character varying, 'camp_manager'::character varying, 'bank_manager'::character varying, 'admin'::character varying])::text[])))
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: audit_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events ALTER COLUMN id SET DEFAULT nextval('public.audit_events_id_seq'::regclass);


--
-- Name: blood_units id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blood_units ALTER COLUMN id SET DEFAULT nextval('public.blood_units_id_seq'::regclass);


--
-- Name: camp_registrations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camp_registrations ALTER COLUMN id SET DEFAULT nextval('public.camp_registrations_id_seq'::regclass);


--
-- Name: campaign_messages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaign_messages ALTER COLUMN id SET DEFAULT nextval('public.campaign_messages_id_seq'::regclass);


--
-- Name: campaigns id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaigns ALTER COLUMN id SET DEFAULT nextval('public.campaigns_id_seq'::regclass);


--
-- Name: camps id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camps ALTER COLUMN id SET DEFAULT nextval('public.camps_id_seq'::regclass);


--
-- Name: deferrals id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deferrals ALTER COLUMN id SET DEFAULT nextval('public.deferrals_id_seq'::regclass);


--
-- Name: donations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations ALTER COLUMN id SET DEFAULT nextval('public.donations_id_seq'::regclass);


--
-- Name: donors id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donors ALTER COLUMN id SET DEFAULT nextval('public.donors_id_seq'::regclass);


--
-- Name: hospital_requests id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hospital_requests ALTER COLUMN id SET DEFAULT nextval('public.hospital_requests_id_seq'::regclass);


--
-- Name: institutions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.institutions ALTER COLUMN id SET DEFAULT nextval('public.institutions_id_seq'::regclass);


--
-- Name: issues id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues ALTER COLUMN id SET DEFAULT nextval('public.issues_id_seq'::regclass);


--
-- Name: reservations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservations ALTER COLUMN id SET DEFAULT nextval('public.reservations_id_seq'::regclass);


--
-- Name: rule_sets id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rule_sets ALTER COLUMN id SET DEFAULT nextval('public.rule_sets_id_seq'::regclass);


--
-- Name: screening_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screening_events ALTER COLUMN id SET DEFAULT nextval('public.screening_events_id_seq'::regclass);


--
-- Name: service_links id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_links ALTER COLUMN id SET DEFAULT nextval('public.service_links_id_seq'::regclass);


--
-- Name: sponsors id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sponsors ALTER COLUMN id SET DEFAULT nextval('public.sponsors_id_seq'::regclass);


--
-- Name: sponsorship_offers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sponsorship_offers ALTER COLUMN id SET DEFAULT nextval('public.sponsorship_offers_id_seq'::regclass);


--
-- Name: state_transitions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.state_transitions ALTER COLUMN id SET DEFAULT nextval('public.state_transitions_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: audit_events audit_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT audit_events_pkey PRIMARY KEY (id);


--
-- Name: blood_units blood_units_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blood_units
    ADD CONSTRAINT blood_units_pkey PRIMARY KEY (id);


--
-- Name: camp_registrations camp_registrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camp_registrations
    ADD CONSTRAINT camp_registrations_pkey PRIMARY KEY (id);


--
-- Name: campaign_messages campaign_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaign_messages
    ADD CONSTRAINT campaign_messages_pkey PRIMARY KEY (id);


--
-- Name: campaigns campaigns_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaigns
    ADD CONSTRAINT campaigns_pkey PRIMARY KEY (id);


--
-- Name: camps camps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camps
    ADD CONSTRAINT camps_pkey PRIMARY KEY (id);


--
-- Name: deferrals deferrals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deferrals
    ADD CONSTRAINT deferrals_pkey PRIMARY KEY (id);


--
-- Name: donations donations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT donations_pkey PRIMARY KEY (id);


--
-- Name: donors donors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donors
    ADD CONSTRAINT donors_pkey PRIMARY KEY (id);


--
-- Name: hospital_requests hospital_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hospital_requests
    ADD CONSTRAINT hospital_requests_pkey PRIMARY KEY (id);


--
-- Name: institutions institutions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.institutions
    ADD CONSTRAINT institutions_pkey PRIMARY KEY (id);


--
-- Name: issues issues_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues
    ADD CONSTRAINT issues_pkey PRIMARY KEY (id);


--
-- Name: reservations reservations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservations
    ADD CONSTRAINT reservations_pkey PRIMARY KEY (id);


--
-- Name: rule_sets rule_sets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rule_sets
    ADD CONSTRAINT rule_sets_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: screening_events screening_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screening_events
    ADD CONSTRAINT screening_events_pkey PRIMARY KEY (id);


--
-- Name: service_links service_links_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_links
    ADD CONSTRAINT service_links_pkey PRIMARY KEY (id);


--
-- Name: sponsors sponsors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sponsors
    ADD CONSTRAINT sponsors_pkey PRIMARY KEY (id);


--
-- Name: sponsorship_offers sponsorship_offers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sponsorship_offers
    ADD CONSTRAINT sponsorship_offers_pkey PRIMARY KEY (id);


--
-- Name: state_transitions state_transitions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.state_transitions
    ADD CONSTRAINT state_transitions_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: index_audit_events_on_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_actor_id ON public.audit_events USING btree (actor_id);


--
-- Name: index_audit_events_on_auditable_type_and_auditable_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_auditable_type_and_auditable_id ON public.audit_events USING btree (auditable_type, auditable_id);


--
-- Name: index_audit_events_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_created_at ON public.audit_events USING btree (created_at);


--
-- Name: index_audit_events_on_institution_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_institution_id ON public.audit_events USING btree (institution_id);


--
-- Name: index_blood_units_on_blood_bank_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blood_units_on_blood_bank_id ON public.blood_units USING btree (blood_bank_id);


--
-- Name: index_blood_units_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blood_units_on_created_by_id ON public.blood_units USING btree (created_by_id);


--
-- Name: index_blood_units_on_donation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blood_units_on_donation_id ON public.blood_units USING btree (donation_id);


--
-- Name: index_blood_units_on_rule_set_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blood_units_on_rule_set_id ON public.blood_units USING btree (rule_set_id);


--
-- Name: index_blood_units_on_screening_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blood_units_on_screening_event_id ON public.blood_units USING btree (screening_event_id);


--
-- Name: index_blood_units_on_unit_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_blood_units_on_unit_code ON public.blood_units USING btree (unit_code);


--
-- Name: index_camp_registrations_on_camp_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_camp_registrations_on_camp_id ON public.camp_registrations USING btree (camp_id);


--
-- Name: index_camp_registrations_on_camp_id_and_donor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_camp_registrations_on_camp_id_and_donor_id ON public.camp_registrations USING btree (camp_id, donor_id);


--
-- Name: index_camp_registrations_on_donor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_camp_registrations_on_donor_id ON public.camp_registrations USING btree (donor_id);


--
-- Name: index_campaign_messages_on_campaign_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_campaign_messages_on_campaign_id ON public.campaign_messages USING btree (campaign_id);


--
-- Name: index_campaign_messages_on_campaign_id_and_donor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_campaign_messages_on_campaign_id_and_donor_id ON public.campaign_messages USING btree (campaign_id, donor_id);


--
-- Name: index_campaign_messages_on_donor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_campaign_messages_on_donor_id ON public.campaign_messages USING btree (donor_id);


--
-- Name: index_campaigns_on_blood_bank_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_campaigns_on_blood_bank_id ON public.campaigns USING btree (blood_bank_id);


--
-- Name: index_campaigns_on_camp_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_campaigns_on_camp_id ON public.campaigns USING btree (camp_id);


--
-- Name: index_campaigns_on_confirmed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_campaigns_on_confirmed_by_id ON public.campaigns USING btree (confirmed_by_id);


--
-- Name: index_campaigns_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_campaigns_on_created_by_id ON public.campaigns USING btree (created_by_id);


--
-- Name: index_campaigns_on_rule_set_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_campaigns_on_rule_set_id ON public.campaigns USING btree (rule_set_id);


--
-- Name: index_camps_on_approved_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_camps_on_approved_by_id ON public.camps USING btree (approved_by_id);


--
-- Name: index_camps_on_blood_bank_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_camps_on_blood_bank_id ON public.camps USING btree (blood_bank_id);


--
-- Name: index_camps_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_camps_on_created_by_id ON public.camps USING btree (created_by_id);


--
-- Name: index_deferrals_on_donor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_deferrals_on_donor_id ON public.deferrals USING btree (donor_id);


--
-- Name: index_deferrals_on_recorded_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_deferrals_on_recorded_by_id ON public.deferrals USING btree (recorded_by_id);


--
-- Name: index_donations_on_blood_bank_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donations_on_blood_bank_id ON public.donations USING btree (blood_bank_id);


--
-- Name: index_donations_on_camp_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donations_on_camp_id ON public.donations USING btree (camp_id);


--
-- Name: index_donations_on_donor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donations_on_donor_id ON public.donations USING btree (donor_id);


--
-- Name: index_donations_on_recorded_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donations_on_recorded_by_id ON public.donations USING btree (recorded_by_id);


--
-- Name: index_donors_on_home_bank_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donors_on_home_bank_id ON public.donors USING btree (home_bank_id);


--
-- Name: index_donors_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_donors_on_user_id ON public.donors USING btree (user_id);


--
-- Name: index_hospital_requests_on_blood_bank_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_hospital_requests_on_blood_bank_id ON public.hospital_requests USING btree (blood_bank_id);


--
-- Name: index_hospital_requests_on_hospital_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_hospital_requests_on_hospital_id ON public.hospital_requests USING btree (hospital_id);


--
-- Name: index_hospital_requests_on_requester_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_hospital_requests_on_requester_id ON public.hospital_requests USING btree (requester_id);


--
-- Name: index_hospital_requests_on_requester_id_and_idempotency_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_hospital_requests_on_requester_id_and_idempotency_key ON public.hospital_requests USING btree (requester_id, idempotency_key) WHERE (idempotency_key IS NOT NULL);


--
-- Name: index_institutions_on_kind_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_institutions_on_kind_and_name ON public.institutions USING btree (kind, name);


--
-- Name: index_issues_on_blood_unit_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_issues_on_blood_unit_id ON public.issues USING btree (blood_unit_id);


--
-- Name: index_issues_on_confirmed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_issues_on_confirmed_by_id ON public.issues USING btree (confirmed_by_id);


--
-- Name: index_issues_on_hospital_request_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_issues_on_hospital_request_id ON public.issues USING btree (hospital_request_id);


--
-- Name: index_issues_on_initiated_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_issues_on_initiated_by_id ON public.issues USING btree (initiated_by_id);


--
-- Name: index_issues_on_reservation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_issues_on_reservation_id ON public.issues USING btree (reservation_id);


--
-- Name: index_issues_one_live_per_reservation; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_issues_one_live_per_reservation ON public.issues USING btree (reservation_id) WHERE ((state)::text <> 'Abandoned'::text);


--
-- Name: index_requests_queue; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_requests_queue ON public.hospital_requests USING btree (blood_bank_id, urgency, tier_entered_at, id);


--
-- Name: index_reservations_on_blood_unit_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_reservations_on_blood_unit_id ON public.reservations USING btree (blood_unit_id);


--
-- Name: index_reservations_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_reservations_on_created_by_id ON public.reservations USING btree (created_by_id);


--
-- Name: index_reservations_on_hospital_request_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_reservations_on_hospital_request_id ON public.reservations USING btree (hospital_request_id);


--
-- Name: index_reservations_on_released_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_reservations_on_released_by_id ON public.reservations USING btree (released_by_id);


--
-- Name: index_reservations_one_active_per_unit; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_reservations_one_active_per_unit ON public.reservations USING btree (blood_unit_id) WHERE ((state)::text = 'Active'::text);


--
-- Name: index_rule_sets_on_activated_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_rule_sets_on_activated_by_id ON public.rule_sets USING btree (activated_by_id);


--
-- Name: index_rule_sets_on_version; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_rule_sets_on_version ON public.rule_sets USING btree (version);


--
-- Name: index_rule_sets_single_active; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_rule_sets_single_active ON public.rule_sets USING btree (active) WHERE active;


--
-- Name: index_screening_events_on_donation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_screening_events_on_donation_id ON public.screening_events USING btree (donation_id);


--
-- Name: index_screening_events_on_recorded_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_screening_events_on_recorded_by_id ON public.screening_events USING btree (recorded_by_id);


--
-- Name: index_service_links_on_blood_bank_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_service_links_on_blood_bank_id ON public.service_links USING btree (blood_bank_id);


--
-- Name: index_service_links_on_blood_bank_id_and_hospital_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_service_links_on_blood_bank_id_and_hospital_id ON public.service_links USING btree (blood_bank_id, hospital_id);


--
-- Name: index_service_links_on_hospital_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_service_links_on_hospital_id ON public.service_links USING btree (hospital_id);


--
-- Name: index_sponsors_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_sponsors_on_user_id ON public.sponsors USING btree (user_id);


--
-- Name: index_sponsorship_offers_on_camp_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sponsorship_offers_on_camp_id ON public.sponsorship_offers USING btree (camp_id);


--
-- Name: index_sponsorship_offers_on_sponsor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sponsorship_offers_on_sponsor_id ON public.sponsorship_offers USING btree (sponsor_id);


--
-- Name: index_state_transitions_on_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_state_transitions_on_actor_id ON public.state_transitions USING btree (actor_id);


--
-- Name: index_state_transitions_on_record; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_state_transitions_on_record ON public.state_transitions USING btree (record_type, record_id);


--
-- Name: index_units_for_stock; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_units_for_stock ON public.blood_units USING btree (blood_bank_id, state, blood_group, component);


--
-- Name: index_users_on_institution_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_institution_id ON public.users USING btree (institution_id);


--
-- Name: index_users_on_lower_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_lower_email ON public.users USING btree (lower((email)::text));


--
-- Name: audit_events audit_events_no_update_delete; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER audit_events_no_update_delete BEFORE DELETE OR UPDATE ON public.audit_events FOR EACH ROW EXECUTE FUNCTION public.audit_events_append_only();


--
-- Name: campaigns fk_rails_0b9cfc48f3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaigns
    ADD CONSTRAINT fk_rails_0b9cfc48f3 FOREIGN KEY (rule_set_id) REFERENCES public.rule_sets(id);


--
-- Name: hospital_requests fk_rails_0f5bf4be45; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hospital_requests
    ADD CONSTRAINT fk_rails_0f5bf4be45 FOREIGN KEY (hospital_id) REFERENCES public.institutions(id);


--
-- Name: campaigns fk_rails_11842c4616; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaigns
    ADD CONSTRAINT fk_rails_11842c4616 FOREIGN KEY (confirmed_by_id) REFERENCES public.users(id);


--
-- Name: sponsors fk_rails_1220e2ca9b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sponsors
    ADD CONSTRAINT fk_rails_1220e2ca9b FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: hospital_requests fk_rails_12a53291a0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hospital_requests
    ADD CONSTRAINT fk_rails_12a53291a0 FOREIGN KEY (requester_id) REFERENCES public.users(id);


--
-- Name: issues fk_rails_14a8817a0c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues
    ADD CONSTRAINT fk_rails_14a8817a0c FOREIGN KEY (blood_unit_id) REFERENCES public.blood_units(id);


--
-- Name: donors fk_rails_1840adf13b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donors
    ADD CONSTRAINT fk_rails_1840adf13b FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: blood_units fk_rails_1898779e08; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blood_units
    ADD CONSTRAINT fk_rails_1898779e08 FOREIGN KEY (donation_id) REFERENCES public.donations(id);


--
-- Name: blood_units fk_rails_36dfb7ab4b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blood_units
    ADD CONSTRAINT fk_rails_36dfb7ab4b FOREIGN KEY (rule_set_id) REFERENCES public.rule_sets(id);


--
-- Name: campaign_messages fk_rails_3c60932cab; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaign_messages
    ADD CONSTRAINT fk_rails_3c60932cab FOREIGN KEY (donor_id) REFERENCES public.donors(id);


--
-- Name: audit_events fk_rails_41272af5ee; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_rails_41272af5ee FOREIGN KEY (institution_id) REFERENCES public.institutions(id);


--
-- Name: blood_units fk_rails_4337705191; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blood_units
    ADD CONSTRAINT fk_rails_4337705191 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: campaign_messages fk_rails_4502c7a5e6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaign_messages
    ADD CONSTRAINT fk_rails_4502c7a5e6 FOREIGN KEY (campaign_id) REFERENCES public.campaigns(id);


--
-- Name: campaigns fk_rails_45cf82c4c8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaigns
    ADD CONSTRAINT fk_rails_45cf82c4c8 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: deferrals fk_rails_47ae702c9f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deferrals
    ADD CONSTRAINT fk_rails_47ae702c9f FOREIGN KEY (recorded_by_id) REFERENCES public.users(id);


--
-- Name: service_links fk_rails_4919b3d18a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_links
    ADD CONSTRAINT fk_rails_4919b3d18a FOREIGN KEY (blood_bank_id) REFERENCES public.institutions(id);


--
-- Name: donors fk_rails_49d4887a6e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donors
    ADD CONSTRAINT fk_rails_49d4887a6e FOREIGN KEY (home_bank_id) REFERENCES public.institutions(id);


--
-- Name: camp_registrations fk_rails_51cbc83603; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camp_registrations
    ADD CONSTRAINT fk_rails_51cbc83603 FOREIGN KEY (donor_id) REFERENCES public.donors(id);


--
-- Name: sponsorship_offers fk_rails_581379b82c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sponsorship_offers
    ADD CONSTRAINT fk_rails_581379b82c FOREIGN KEY (sponsor_id) REFERENCES public.sponsors(id);


--
-- Name: reservations fk_rails_5848f33de5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservations
    ADD CONSTRAINT fk_rails_5848f33de5 FOREIGN KEY (hospital_request_id) REFERENCES public.hospital_requests(id);


--
-- Name: reservations fk_rails_697f696d71; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservations
    ADD CONSTRAINT fk_rails_697f696d71 FOREIGN KEY (released_by_id) REFERENCES public.users(id);


--
-- Name: screening_events fk_rails_6f09caba92; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screening_events
    ADD CONSTRAINT fk_rails_6f09caba92 FOREIGN KEY (donation_id) REFERENCES public.donations(id);


--
-- Name: state_transitions fk_rails_7d0ec74aae; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.state_transitions
    ADD CONSTRAINT fk_rails_7d0ec74aae FOREIGN KEY (actor_id) REFERENCES public.users(id);


--
-- Name: issues fk_rails_7f77ae426f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues
    ADD CONSTRAINT fk_rails_7f77ae426f FOREIGN KEY (confirmed_by_id) REFERENCES public.users(id);


--
-- Name: users fk_rails_7fcf39ca13; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT fk_rails_7fcf39ca13 FOREIGN KEY (institution_id) REFERENCES public.institutions(id);


--
-- Name: camps fk_rails_841111d925; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camps
    ADD CONSTRAINT fk_rails_841111d925 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: deferrals fk_rails_8555f71239; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deferrals
    ADD CONSTRAINT fk_rails_8555f71239 FOREIGN KEY (donor_id) REFERENCES public.donors(id);


--
-- Name: reservations fk_rails_85d57d72c4; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservations
    ADD CONSTRAINT fk_rails_85d57d72c4 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: donations fk_rails_8c38b0202b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT fk_rails_8c38b0202b FOREIGN KEY (recorded_by_id) REFERENCES public.users(id);


--
-- Name: donations fk_rails_9777b2a656; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT fk_rails_9777b2a656 FOREIGN KEY (camp_id) REFERENCES public.camps(id);


--
-- Name: donations fk_rails_99efe83b7b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT fk_rails_99efe83b7b FOREIGN KEY (blood_bank_id) REFERENCES public.institutions(id);


--
-- Name: reservations fk_rails_a3a68eefef; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reservations
    ADD CONSTRAINT fk_rails_a3a68eefef FOREIGN KEY (blood_unit_id) REFERENCES public.blood_units(id);


--
-- Name: campaigns fk_rails_ae9189a2ca; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaigns
    ADD CONSTRAINT fk_rails_ae9189a2ca FOREIGN KEY (camp_id) REFERENCES public.camps(id);


--
-- Name: camps fk_rails_b9f56fa274; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camps
    ADD CONSTRAINT fk_rails_b9f56fa274 FOREIGN KEY (blood_bank_id) REFERENCES public.institutions(id);


--
-- Name: blood_units fk_rails_bd87920d5d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blood_units
    ADD CONSTRAINT fk_rails_bd87920d5d FOREIGN KEY (blood_bank_id) REFERENCES public.institutions(id);


--
-- Name: camps fk_rails_be6d563ff0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camps
    ADD CONSTRAINT fk_rails_be6d563ff0 FOREIGN KEY (approved_by_id) REFERENCES public.users(id);


--
-- Name: blood_units fk_rails_c81d977904; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blood_units
    ADD CONSTRAINT fk_rails_c81d977904 FOREIGN KEY (screening_event_id) REFERENCES public.screening_events(id);


--
-- Name: issues fk_rails_c9c2499fc0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues
    ADD CONSTRAINT fk_rails_c9c2499fc0 FOREIGN KEY (reservation_id) REFERENCES public.reservations(id);


--
-- Name: sponsorship_offers fk_rails_dcc90e14bb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sponsorship_offers
    ADD CONSTRAINT fk_rails_dcc90e14bb FOREIGN KEY (camp_id) REFERENCES public.camps(id);


--
-- Name: audit_events fk_rails_dd1f3a471a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_rails_dd1f3a471a FOREIGN KEY (actor_id) REFERENCES public.users(id);


--
-- Name: hospital_requests fk_rails_de12bcbcad; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hospital_requests
    ADD CONSTRAINT fk_rails_de12bcbcad FOREIGN KEY (blood_bank_id) REFERENCES public.institutions(id);


--
-- Name: service_links fk_rails_de5bfe21c7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_links
    ADD CONSTRAINT fk_rails_de5bfe21c7 FOREIGN KEY (hospital_id) REFERENCES public.institutions(id);


--
-- Name: campaigns fk_rails_df99ab464c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaigns
    ADD CONSTRAINT fk_rails_df99ab464c FOREIGN KEY (blood_bank_id) REFERENCES public.institutions(id);


--
-- Name: donations fk_rails_e98b3f6fbe; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT fk_rails_e98b3f6fbe FOREIGN KEY (donor_id) REFERENCES public.donors(id);


--
-- Name: issues fk_rails_ea1ade7ef7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues
    ADD CONSTRAINT fk_rails_ea1ade7ef7 FOREIGN KEY (hospital_request_id) REFERENCES public.hospital_requests(id);


--
-- Name: camp_registrations fk_rails_ea4fcf45ba; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.camp_registrations
    ADD CONSTRAINT fk_rails_ea4fcf45ba FOREIGN KEY (camp_id) REFERENCES public.camps(id);


--
-- Name: rule_sets fk_rails_f65bcfbb51; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rule_sets
    ADD CONSTRAINT fk_rails_f65bcfbb51 FOREIGN KEY (activated_by_id) REFERENCES public.users(id);


--
-- Name: screening_events fk_rails_fcc77a4568; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screening_events
    ADD CONSTRAINT fk_rails_fcc77a4568 FOREIGN KEY (recorded_by_id) REFERENCES public.users(id);


--
-- Name: issues fk_rails_fea88c2d3a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.issues
    ADD CONSTRAINT fk_rails_fea88c2d3a FOREIGN KEY (initiated_by_id) REFERENCES public.users(id);


--
-- Name: ar_internal_metadata; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ar_internal_metadata ENABLE ROW LEVEL SECURITY;

--
-- Name: audit_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.audit_events ENABLE ROW LEVEL SECURITY;

--
-- Name: blood_units; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.blood_units ENABLE ROW LEVEL SECURITY;

--
-- Name: camp_registrations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.camp_registrations ENABLE ROW LEVEL SECURITY;

--
-- Name: campaign_messages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.campaign_messages ENABLE ROW LEVEL SECURITY;

--
-- Name: campaigns; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.campaigns ENABLE ROW LEVEL SECURITY;

--
-- Name: camps; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.camps ENABLE ROW LEVEL SECURITY;

--
-- Name: deferrals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.deferrals ENABLE ROW LEVEL SECURITY;

--
-- Name: donations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.donations ENABLE ROW LEVEL SECURITY;

--
-- Name: donors; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.donors ENABLE ROW LEVEL SECURITY;

--
-- Name: hospital_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.hospital_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: institutions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.institutions ENABLE ROW LEVEL SECURITY;

--
-- Name: issues; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.issues ENABLE ROW LEVEL SECURITY;

--
-- Name: reservations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.reservations ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_sets; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.rule_sets ENABLE ROW LEVEL SECURITY;

--
-- Name: schema_migrations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.schema_migrations ENABLE ROW LEVEL SECURITY;

--
-- Name: screening_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.screening_events ENABLE ROW LEVEL SECURITY;

--
-- Name: service_links; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.service_links ENABLE ROW LEVEL SECURITY;

--
-- Name: sponsors; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.sponsors ENABLE ROW LEVEL SECURITY;

--
-- Name: sponsorship_offers; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.sponsorship_offers ENABLE ROW LEVEL SECURITY;

--
-- Name: state_transitions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.state_transitions ENABLE ROW LEVEL SECURITY;

--
-- Name: users; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261206000006'),
('20261206000005'),
('20261206000004'),
('20261206000003'),
('20261206000002'),
('20261206000001');

