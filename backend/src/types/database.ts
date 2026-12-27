export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "14.5"
  }
  public: {
    Tables: {
      assistant_messages: {
        Row: {
          channel: string
          content: string
          created_at: string
          external_message_id: string | null
          id: string
          rich: Json | null
          role: string
          turn_id: string | null
          user_id: string
        }
        Insert: {
          channel: string
          content: string
          created_at?: string
          external_message_id?: string | null
          id?: string
          rich?: Json | null
          role: string
          turn_id?: string | null
          user_id: string
        }
        Update: {
          channel?: string
          content?: string
          created_at?: string
          external_message_id?: string | null
          id?: string
          rich?: Json | null
          role?: string
          turn_id?: string | null
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "assistant_messages_turn_id_fkey"
            columns: ["turn_id"]
            isOneToOne: false
            referencedRelation: "assistant_turns"
            referencedColumns: ["id"]
          },
        ]
      }
      assistant_settings: {
        Row: {
          created_at: string
          daily_turn_cap: number
          enabled: boolean
          id: boolean
          max_steps: number
          model: string
          suggested_replies: boolean
          system_prompt: string | null
          updated_at: string
        }
        Insert: {
          created_at?: string
          daily_turn_cap?: number
          enabled?: boolean
          id?: boolean
          max_steps?: number
          model?: string
          suggested_replies?: boolean
          system_prompt?: string | null
          updated_at?: string
        }
        Update: {
          created_at?: string
          daily_turn_cap?: number
          enabled?: boolean
          id?: boolean
          max_steps?: number
          model?: string
          suggested_replies?: boolean
          system_prompt?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      assistant_turns: {
        Row: {
          cached_tokens: number | null
          channel: string
          completion_tokens: number | null
          cost_usd: number | null
          created_at: string
          duration_ms: number | null
          error: string | null
          id: string
          model: string | null
          plan: Json | null
          prompt_tokens: number | null
          provider: string | null
          status: string
          steps: number
          tool_names: string[]
          user_id: string
        }
        Insert: {
          cached_tokens?: number | null
          channel: string
          completion_tokens?: number | null
          cost_usd?: number | null
          created_at?: string
          duration_ms?: number | null
          error?: string | null
          id?: string
          model?: string | null
          plan?: Json | null
          prompt_tokens?: number | null
          provider?: string | null
          status: string
          steps?: number
          tool_names?: string[]
          user_id: string
        }
        Update: {
          cached_tokens?: number | null
          channel?: string
          completion_tokens?: number | null
          cost_usd?: number | null
          created_at?: string
          duration_ms?: number | null
          error?: string | null
          id?: string
          model?: string | null
          plan?: Json | null
          prompt_tokens?: number | null
          provider?: string | null
          status?: string
          steps?: number
          tool_names?: string[]
          user_id?: string
        }
        Relationships: []
      }
      billing_accounts: {
        Row: {
          created_at: string
          credit_balance: number
          plan: string
          plan_expires_at: string | null
          plan_source: string
          store: string | null
          updated_at: string
          user_id: string
        }
        Insert: {
          created_at?: string
          credit_balance?: number
          plan?: string
          plan_expires_at?: string | null
          plan_source?: string
          store?: string | null
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          credit_balance?: number
          plan?: string
          plan_expires_at?: string | null
          plan_source?: string
          store?: string | null
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
      billing_settings: {
        Row: {
          created_at: string
          first_list_credits: number
          first_web_visit_credits: number
          free_daily_analyses: number
          id: boolean
          mock_purchases: boolean
          premium_daily_analyses: number
          updated_at: string
        }
        Insert: {
          created_at?: string
          first_list_credits?: number
          first_web_visit_credits?: number
          free_daily_analyses?: number
          id?: boolean
          mock_purchases?: boolean
          premium_daily_analyses?: number
          updated_at?: string
        }
        Update: {
          created_at?: string
          first_list_credits?: number
          first_web_visit_credits?: number
          free_daily_analyses?: number
          id?: boolean
          mock_purchases?: boolean
          premium_daily_analyses?: number
          updated_at?: string
        }
        Relationships: []
      }
      channel_identities: {
        Row: {
          created_at: string
          display_name: string | null
          external_id: string
          profile_synced_at: string | null
          provider: string
          user_id: string
          username: string | null
        }
        Insert: {
          created_at?: string
          display_name?: string | null
          external_id: string
          profile_synced_at?: string | null
          provider: string
          user_id: string
          username?: string | null
        }
        Update: {
          created_at?: string
          display_name?: string | null
          external_id?: string
          profile_synced_at?: string | null
          provider?: string
          user_id?: string
          username?: string | null
        }
        Relationships: []
      }
      credit_ledger: {
        Row: {
          balance_after: number
          created_at: string
          delta: number
          id: number
          reason: string
          ref: string
          user_id: string
        }
        Insert: {
          balance_after: number
          created_at?: string
          delta: number
          id?: number
          reason: string
          ref: string
          user_id: string
        }
        Update: {
          balance_after?: number
          created_at?: string
          delta?: number
          id?: number
          reason?: string
          ref?: string
          user_id?: string
        }
        Relationships: []
      }
      google_api_usage: {
        Row: {
          calls: number
          month: string
          sku: string
        }
        Insert: {
          calls?: number
          month: string
          sku: string
        }
        Update: {
          calls?: number
          month?: string
          sku?: string
        }
        Relationships: []
      }
      instagram_accounts: {
        Row: {
          access_token: string
          account_id: string
          created_at: string
          expires_at: string | null
          refreshed_at: string | null
          updated_at: string
        }
        Insert: {
          access_token: string
          account_id: string
          created_at?: string
          expires_at?: string | null
          refreshed_at?: string | null
          updated_at?: string
        }
        Update: {
          access_token?: string
          account_id?: string
          created_at?: string
          expires_at?: string | null
          refreshed_at?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      instagram_messages: {
        Row: {
          account_id: string
          attachments: Json
          attempts: number
          created_at: string
          finished_at: string | null
          intent: string | null
          last_error: string | null
          locked_until: string | null
          mid: string
          next_attempt_at: string
          payload: Json
          recognition_id: string | null
          replies_sent: number
          sender_id: string
          sent_at: string
          status: string
          submitted_at: string | null
          text: string | null
          updated_at: string
          user_id: string | null
        }
        Insert: {
          account_id: string
          attachments?: Json
          attempts?: number
          created_at?: string
          finished_at?: string | null
          intent?: string | null
          last_error?: string | null
          locked_until?: string | null
          mid: string
          next_attempt_at?: string
          payload: Json
          recognition_id?: string | null
          replies_sent?: number
          sender_id: string
          sent_at: string
          status?: string
          submitted_at?: string | null
          text?: string | null
          updated_at?: string
          user_id?: string | null
        }
        Update: {
          account_id?: string
          attachments?: Json
          attempts?: number
          created_at?: string
          finished_at?: string | null
          intent?: string | null
          last_error?: string | null
          locked_until?: string | null
          mid?: string
          next_attempt_at?: string
          payload?: Json
          recognition_id?: string | null
          replies_sent?: number
          sender_id?: string
          sent_at?: string
          status?: string
          submitted_at?: string | null
          text?: string | null
          updated_at?: string
          user_id?: string | null
        }
        Relationships: []
      }
      list_places: {
        Row: {
          created_at: string
          id: string
          list_id: string
          owner_user_id: string
          saved_place_id: string
          updated_at: string
        }
        Insert: {
          created_at?: string
          id?: string
          list_id: string
          owner_user_id: string
          saved_place_id: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          id?: string
          list_id?: string
          owner_user_id?: string
          saved_place_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "list_places_list_id_fkey"
            columns: ["list_id"]
            isOneToOne: false
            referencedRelation: "user_lists"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "list_places_list_id_owner_user_id_fkey"
            columns: ["list_id", "owner_user_id"]
            isOneToOne: false
            referencedRelation: "user_lists"
            referencedColumns: ["id", "owner_user_id"]
          },
          {
            foreignKeyName: "list_places_user_place_id_fkey"
            columns: ["saved_place_id"]
            isOneToOne: false
            referencedRelation: "saved_places"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "list_places_user_place_id_owner_user_id_fkey"
            columns: ["saved_place_id", "owner_user_id"]
            isOneToOne: false
            referencedRelation: "saved_places"
            referencedColumns: ["id", "owner_user_id"]
          },
        ]
      }
      place_photos: {
        Row: {
          author_name: string | null
          author_uri: string | null
          fingerprint: string
          from_venue: boolean
          google_maps_uri: string | null
          height: number | null
          place_id: string
          position: number
          storage_path: string
          stored_at: string
          width: number | null
        }
        Insert: {
          author_name?: string | null
          author_uri?: string | null
          fingerprint: string
          from_venue?: boolean
          google_maps_uri?: string | null
          height?: number | null
          place_id: string
          position: number
          storage_path: string
          stored_at?: string
          width?: number | null
        }
        Update: {
          author_name?: string | null
          author_uri?: string | null
          fingerprint?: string
          from_venue?: boolean
          google_maps_uri?: string | null
          height?: number | null
          place_id?: string
          position?: number
          storage_path?: string
          stored_at?: string
          width?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "place_photos_place_id_fkey"
            columns: ["place_id"]
            isOneToOne: false
            referencedRelation: "places"
            referencedColumns: ["id"]
          },
        ]
      }
      places: {
        Row: {
          address: string | null
          business_status: string | null
          category: string | null
          city: string | null
          country: string | null
          created_at: string
          district: string | null
          geo_location: unknown
          google_basics_refreshed_at: string
          google_details_refreshed_at: string | null
          google_maps_uri: string | null
          google_missing_at: string | null
          google_moved_place_id: string | null
          google_place_id: string | null
          google_refresh_claimed_at: string | null
          id: string
          instagram_username: string | null
          location: Json | null
          name: string
          opening_hours: Json | null
          phone_number: string | null
          price_level: number | null
          rating: number | null
          rating_count: number | null
          recommendations: Json
          short_formatted_address: string | null
          thumbnail_url: string | null
          types: Json | null
          updated_at: string
          website_url: string | null
          utc_offset_minutes: number | null
        }
        Insert: {
          address?: string | null
          business_status?: string | null
          category?: string | null
          city?: string | null
          country?: string | null
          created_at?: string
          district?: string | null
          geo_location?: unknown
          google_basics_refreshed_at?: string
          google_details_refreshed_at?: string | null
          google_maps_uri?: string | null
          google_missing_at?: string | null
          google_moved_place_id?: string | null
          google_place_id?: string | null
          google_refresh_claimed_at?: string | null
          id?: string
          instagram_username?: string | null
          location?: Json | null
          name: string
          opening_hours?: Json | null
          phone_number?: string | null
          price_level?: number | null
          rating?: number | null
          rating_count?: number | null
          recommendations?: Json
          short_formatted_address?: string | null
          thumbnail_url?: string | null
          types?: Json | null
          updated_at?: string
          website_url?: string | null
          utc_offset_minutes?: number | null
        }
        Update: {
          address?: string | null
          business_status?: string | null
          category?: string | null
          city?: string | null
          country?: string | null
          created_at?: string
          district?: string | null
          geo_location?: unknown
          google_basics_refreshed_at?: string
          google_details_refreshed_at?: string | null
          google_maps_uri?: string | null
          google_missing_at?: string | null
          google_moved_place_id?: string | null
          google_place_id?: string | null
          google_refresh_claimed_at?: string | null
          id?: string
          instagram_username?: string | null
          location?: Json | null
          name?: string
          opening_hours?: Json | null
          phone_number?: string | null
          price_level?: number | null
          rating?: number | null
          rating_count?: number | null
          recommendations?: Json
          short_formatted_address?: string | null
          thumbnail_url?: string | null
          types?: Json | null
          updated_at?: string
          website_url?: string | null
          utc_offset_minutes?: number | null
        }
        Relationships: []
      }
      recognition_quota_denials: {
        Row: {
          created_at: string
          id: number
          plan: string
          user_id: string
        }
        Insert: {
          created_at?: string
          id?: number
          plan: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: number
          plan?: string
          user_id?: string
        }
        Relationships: []
      }
      recognition_results: {
        Row: {
          caption: string | null
          created_at: string
          id: string
          names_elsewhere: boolean
          places: Json
          source_thumbnail_url: string | null
          source_type: string | null
          source_url: string
          updated_at: string
          video_url: string | null
          author_username: string | null
          transcript: Json | null
          addresses_the_ai: boolean
        }
        Insert: {
          caption?: string | null
          created_at?: string
          id?: string
          names_elsewhere?: boolean
          places?: Json
          source_thumbnail_url?: string | null
          source_type?: string | null
          source_url: string
          updated_at?: string
          video_url?: string | null
          author_username?: string | null
          transcript?: Json | null
          addresses_the_ai?: boolean
        }
        Update: {
          caption?: string | null
          created_at?: string
          id?: string
          names_elsewhere?: boolean
          places?: Json
          source_thumbnail_url?: string | null
          source_type?: string | null
          source_url?: string
          updated_at?: string
          video_url?: string | null
          author_username?: string | null
          transcript?: Json | null
          addresses_the_ai?: boolean
        }
        Relationships: []
      }
      recognition_transcripts: {
        Row: {
          created_at: string
          full_text: string
          id: string
          language: string | null
          model: string | null
          result_id: string
          segments: Json
        }
        Insert: {
          created_at?: string
          full_text: string
          id?: string
          language?: string | null
          model?: string | null
          result_id: string
          segments?: Json
        }
        Update: {
          created_at?: string
          full_text?: string
          id?: string
          language?: string | null
          model?: string | null
          result_id?: string
          segments?: Json
        }
        Relationships: [
          {
            foreignKeyName: "recognition_transcripts_result_id_fkey"
            columns: ["result_id"]
            isOneToOne: true
            referencedRelation: "recognition_results"
            referencedColumns: ["id"]
          },
        ]
      }
      recognition_result_places: {
        Row: {
          confidence: number | null
          place_id: string
          position: number
          result_id: string
        }
        Insert: {
          confidence?: number | null
          place_id: string
          position: number
          result_id: string
        }
        Update: {
          confidence?: number | null
          place_id?: string
          position?: number
          result_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "recognition_result_places_place_id_fkey"
            columns: ["place_id"]
            isOneToOne: false
            referencedRelation: "places"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "recognition_result_places_result_id_fkey"
            columns: ["result_id"]
            isOneToOne: false
            referencedRelation: "recognition_results"
            referencedColumns: ["id"]
          },
        ]
      }
      place_mentions: {
        Row: {
          caption_end: number | null
          caption_start: number | null
          created_at: string
          end_s: number | null
          id: string
          on_screen_text: string | null
          place_id: string
          result_id: string
          slide_index: number | null
          source: string
          start_s: number | null
          transcript_id: string | null
        }
        Insert: {
          caption_end?: number | null
          caption_start?: number | null
          created_at?: string
          end_s?: number | null
          id?: string
          on_screen_text?: string | null
          place_id: string
          result_id: string
          slide_index?: number | null
          source: string
          start_s?: number | null
          transcript_id?: string | null
        }
        Update: {
          caption_end?: number | null
          caption_start?: number | null
          created_at?: string
          end_s?: number | null
          id?: string
          on_screen_text?: string | null
          place_id?: string
          result_id?: string
          slide_index?: number | null
          source?: string
          start_s?: number | null
          transcript_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "place_mentions_result_id_place_id_fkey"
            columns: ["result_id", "place_id"]
            isOneToOne: false
            referencedRelation: "recognition_result_places"
            referencedColumns: ["result_id", "place_id"]
          },
          {
            foreignKeyName: "place_mentions_transcript_id_fkey"
            columns: ["transcript_id"]
            isOneToOne: false
            referencedRelation: "recognition_transcripts"
            referencedColumns: ["id"]
          },
        ]
      }
      evidence_jobs: {
        Row: {
          attempts: number
          available_at: string
          completion_tokens: number | null
          cost_usd: number | null
          created_at: string
          finished_at: string | null
          id: number
          kind: string
          last_error: string | null
          locked_until: string | null
          model: string | null
          prompt_tokens: number | null
          status: string
          subject_id: string
        }
        Insert: {
          attempts?: number
          available_at?: string
          completion_tokens?: number | null
          cost_usd?: number | null
          created_at?: string
          finished_at?: string | null
          id?: never
          kind: string
          last_error?: string | null
          locked_until?: string | null
          model?: string | null
          prompt_tokens?: number | null
          status?: string
          subject_id: string
        }
        Update: {
          attempts?: number
          available_at?: string
          completion_tokens?: number | null
          cost_usd?: number | null
          created_at?: string
          finished_at?: string | null
          id?: never
          kind?: string
          last_error?: string | null
          locked_until?: string | null
          model?: string | null
          prompt_tokens?: number | null
          status?: string
          subject_id?: string
        }
        Relationships: []
      }
      recognition_runs: {
        Row: {
          analysis_ms: number | null
          attempt: number
          cached_tokens: number | null
          completion_tokens: number | null
          cost_usd: number | null
          error_message: string | null
          failed_step: string | null
          fetch_method: string | null
          fetch_ms: number | null
          finished_at: string
          id: string
          match_ms: number | null
          media_bytes: number | null
          media_kind: string | null
          model: string | null
          outcome: string
          places_extracted: number | null
          places_matched: number | null
          prompt_tokens: number | null
          provider: string | null
          reasoning_tokens: number | null
          save_ms: number | null
          started_at: string
          task_id: string
          thumbnails_ms: number | null
          total_ms: number
        }
        Insert: {
          analysis_ms?: number | null
          attempt: number
          cached_tokens?: number | null
          completion_tokens?: number | null
          cost_usd?: number | null
          error_message?: string | null
          failed_step?: string | null
          fetch_method?: string | null
          fetch_ms?: number | null
          finished_at?: string
          id?: string
          match_ms?: number | null
          media_bytes?: number | null
          media_kind?: string | null
          model?: string | null
          outcome: string
          places_extracted?: number | null
          places_matched?: number | null
          prompt_tokens?: number | null
          provider?: string | null
          reasoning_tokens?: number | null
          save_ms?: number | null
          started_at: string
          task_id: string
          thumbnails_ms?: number | null
          total_ms: number
        }
        Update: {
          analysis_ms?: number | null
          attempt?: number
          cached_tokens?: number | null
          completion_tokens?: number | null
          cost_usd?: number | null
          error_message?: string | null
          failed_step?: string | null
          fetch_method?: string | null
          fetch_ms?: number | null
          finished_at?: string
          id?: string
          match_ms?: number | null
          media_bytes?: number | null
          media_kind?: string | null
          model?: string | null
          outcome?: string
          places_extracted?: number | null
          places_matched?: number | null
          prompt_tokens?: number | null
          provider?: string | null
          reasoning_tokens?: number | null
          save_ms?: number | null
          started_at?: string
          task_id?: string
          thumbnails_ms?: number | null
          total_ms?: number
        }
        Relationships: [
          {
            foreignKeyName: "recognition_runs_task_id_fkey"
            columns: ["task_id"]
            isOneToOne: false
            referencedRelation: "recognition_tasks"
            referencedColumns: ["id"]
          },
        ]
      }
      recognition_tasks: {
        Row: {
          available_at: string
          charge: string | null
          charge_status: string | null
          created_at: string
          error_message: string | null
          finished_at: string | null
          id: string
          idempotency_key: string | null
          options: Json
          owner_user_id: string
          result_id: string | null
          retry_count: number
          source_media: Json | null
          source_url: string
          started_at: string | null
          status: string
          updated_at: string
          stage: string | null
        }
        Insert: {
          available_at?: string
          charge?: string | null
          charge_status?: string | null
          created_at?: string
          error_message?: string | null
          finished_at?: string | null
          id?: string
          idempotency_key?: string | null
          options?: Json
          owner_user_id: string
          result_id?: string | null
          retry_count?: number
          source_media?: Json | null
          source_url: string
          started_at?: string | null
          status?: string
          updated_at?: string
          stage?: string | null
        }
        Update: {
          available_at?: string
          charge?: string | null
          charge_status?: string | null
          created_at?: string
          error_message?: string | null
          finished_at?: string | null
          id?: string
          idempotency_key?: string | null
          options?: Json
          owner_user_id?: string
          result_id?: string | null
          retry_count?: number
          source_media?: Json | null
          source_url?: string
          started_at?: string | null
          status?: string
          updated_at?: string
          stage?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "recognition_tasks_result_id_fkey"
            columns: ["result_id"]
            isOneToOne: false
            referencedRelation: "recognition_results"
            referencedColumns: ["id"]
          },
        ]
      }
      saved_places: {
        Row: {
          created_at: string
          id: string
          notes: string | null
          owner_user_id: string
          place_id: string
          updated_at: string
          source_recognition_task_id: string | null
        }
        Insert: {
          created_at?: string
          id?: string
          notes?: string | null
          owner_user_id: string
          place_id: string
          updated_at?: string
          source_recognition_task_id?: string | null
        }
        Update: {
          created_at?: string
          id?: string
          notes?: string | null
          owner_user_id?: string
          place_id?: string
          updated_at?: string
          source_recognition_task_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "saved_places_source_recognition_task_id_fkey"
            columns: ["source_recognition_task_id"]
            isOneToOne: false
            referencedRelation: "recognition_tasks"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "user_places_place_id_fkey"
            columns: ["place_id"]
            isOneToOne: false
            referencedRelation: "places"
            referencedColumns: ["id"]
          },
        ]
      }
      user_lists: {
        Row: {
          created_at: string
          description: string | null
          emoji: string | null
          id: string
          owner_user_id: string
          title: string
          updated_at: string
          cover_category: string | null
        }
        Insert: {
          created_at?: string
          description?: string | null
          emoji?: string | null
          id?: string
          owner_user_id: string
          title: string
          updated_at?: string
          cover_category?: string | null
        }
        Update: {
          created_at?: string
          description?: string | null
          emoji?: string | null
          id?: string
          owner_user_id?: string
          title?: string
          updated_at?: string
          cover_category?: string | null
        }
        Relationships: []
      }
      user_visits: {
        Row: {
          created_at: string
          id: string
          note: string | null
          owner_user_id: string
          saved_place_id: string
          updated_at: string
          visited_at: string
        }
        Insert: {
          created_at?: string
          id?: string
          note?: string | null
          owner_user_id: string
          saved_place_id: string
          updated_at?: string
          visited_at: string
        }
        Update: {
          created_at?: string
          id?: string
          note?: string | null
          owner_user_id?: string
          saved_place_id?: string
          updated_at?: string
          visited_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "user_visits_user_place_id_fkey"
            columns: ["saved_place_id"]
            isOneToOne: false
            referencedRelation: "saved_places"
            referencedColumns: ["id"]
          },
        ]
      }
      users: {
        Row: {
          avatar_url: string | null
          created_at: string
          first_name: string | null
          id: string
          last_name: string | null
          phone: string | null
          updated_at: string
          username: string
        }
        Insert: {
          avatar_url?: string | null
          created_at?: string
          first_name?: string | null
          id: string
          last_name?: string | null
          phone?: string | null
          updated_at?: string
          username: string
        }
        Update: {
          avatar_url?: string | null
          created_at?: string
          first_name?: string | null
          id?: string
          last_name?: string | null
          phone?: string | null
          updated_at?: string
          username?: string
        }
        Relationships: []
      }
      web_sign_in_links: {
        Row: {
          code_hash: string
          created_at: string
          id: string
          user_id: string
        }
        Insert: {
          code_hash: string
          created_at?: string
          id?: string
          user_id: string
        }
        Update: {
          code_hash?: string
          created_at?: string
          id?: string
          user_id?: string
        }
        Relationships: []
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      assistant_ops_detail: {
        Args: { p_turn_id: string }
        Returns: Json
      }
      assistant_ops_list: {
        Args: { p_limit: number }
        Returns: Json
      }
      assistant_ops_stats: {
        Args: { p_bucket: string; p_since: string }
        Returns: Json
      }
      billing_effective_plan: {
        Args: { p_expires_at: string; p_plan: string }
        Returns: string
      }
      billing_ops_ledger: {
        Args: { p_limit: number }
        Returns: Json
      }
      billing_ops_people: {
        Args: { p_limit: number; p_query: string }
        Returns: Json
      }
      billing_ops_stats: {
        Args: { p_bucket: string; p_since: string }
        Returns: Json
      }
      billing_status: {
        Args: { p_user_id: string }
        Returns: Json
      }
      claim_task_reward: {
        Args: { p_task: string; p_user_id: string }
        Returns: Json
      }
      create_recognition_task: {
        Args: {
          p_idempotency_key: string | null
          p_options: Json
          p_owner_user_id: string
          p_source_media: Json | null
          p_source_url: string
        }
        Returns: Json
      }
      grant_credits: {
        Args: {
          p_delta: number
          p_reason: string
          p_ref: string
          p_user_id: string
        }
        Returns: Json
      }
      set_billing_plan: {
        Args: {
          p_expires_at: string | null
          p_plan: string
          p_source: string
          p_store: string | null
          p_user_id: string
        }
        Returns: Json
      }
      claim_instagram_messages: {
        Args: { p_lease_seconds: number; p_limit: number }
        Returns: {
          account_id: string
          attachments: Json
          attempts: number
          created_at: string
          finished_at: string | null
          intent: string | null
          last_error: string | null
          locked_until: string | null
          mid: string
          next_attempt_at: string
          payload: Json
          recognition_id: string | null
          replies_sent: number
          sender_id: string
          sent_at: string
          status: string
          submitted_at: string | null
          text: string | null
          updated_at: string
          user_id: string | null
        }[]
        SetofOptions: {
          from: "*"
          to: "instagram_messages"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      claim_evidence_jobs: {
        Args: { p_lease_seconds: number; p_limit: number }
        Returns: {
          attempts: number
          available_at: string
          completion_tokens: number | null
          cost_usd: number | null
          created_at: string
          finished_at: string | null
          id: number
          kind: string
          last_error: string | null
          locked_until: string | null
          model: string | null
          prompt_tokens: number | null
          status: string
          subject_id: string
        }[]
        SetofOptions: {
          from: "*"
          to: "evidence_jobs"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      claim_place_refreshes_within_month: {
        Args: {
          p_max: number
          p_monthly_limit: number
          p_place_ids: string[]
          p_stale_days: number
          p_tier: string
        }
        Returns: {
          google_place_id: string
          name: string
          place_id: string
        }[]
      }
      count_google_api_calls: {
        Args: { p_calls?: number; p_sku: string }
        Returns: undefined
      }
      enqueue_result_attribution: {
        Args: { p_result_ids: string[] }
        Returns: number
      }
      google_billing_month: {
        Args: { p_at: string }
        Returns: string
      }
      google_places_ops_stats: {
        Args: { p_limit?: number; p_months?: number }
        Returns: Json
      }
      finish_evidence_job: {
        Args: {
          p_completion_tokens: number | null
          p_cost_usd: number | null
          p_error: string | null
          p_id: number
          p_model: string | null
          p_outcome: string
          p_prompt_tokens: number | null
          p_retry_seconds: number
        }
        Returns: undefined
      }
      replace_result_mentions: {
        Args: {
          p_caption_md5: string
          p_mentions: Json
          p_result_id: string
          p_transcript_id: string | null
        }
        Returns: boolean
      }
      save_recognition_result: {
        Args: {
          p_places: Json
          p_result: Json
          p_source_url: string
          p_transcript: Json | null
        }
        Returns: string
      }
      claim_recognitions: {
        Args: { p_claim_limit?: number; p_worker_identifier: string }
        Returns: {
          available_at: string
          created_at: string
          error_message: string | null
          finished_at: string | null
          id: string
          idempotency_key: string | null
          options: Json
          owner_user_id: string
          result_id: string | null
          retry_count: number
          source_media: Json | null
          source_url: string
          started_at: string | null
          status: string
          updated_at: string
        }[]
        SetofOptions: {
          from: "*"
          to: "recognition_tasks"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      count_nearby_saved_places: {
        Args: {
          p_category?: string
          p_lat: number
          p_lng: number
          p_radius_m?: number
          p_user_id: string
        }
        Returns: number
      }
      get_library_category_counts: {
        Args: { p_user_id: string }
        Returns: {
          category: string
          place_count: number
        }[]
      }
      get_library_district_counts: {
        Args: { p_user_id: string }
        Returns: {
          city: string
          district: string
          place_count: number
        }[]
      }
      get_nearby_saved_places: {
        Args: {
          p_category?: string
          p_lat: number
          p_limit?: number
          p_lng: number
          p_offset?: number
          p_radius_m?: number
          p_user_id: string
        }
        Returns: {
          address: string
          business_status: string
          category: string
          city: string
          country: string
          distance_m: number
          district: string
          google_maps_uri: string
          google_place_id: string
          id: string
          instagram_username: string
          location: Json
          name: string
          notes: string
          opening_hours: Json
          phone_number: string
          price_level: number
          rating: number
          rating_count: number
          recommendations: Json
          saved_at: string
          saved_place_id: string
          short_formatted_address: string
          thumbnail_url: string
          types: Json
          website_url: string
        }[]
      }
      instagram_ops_stats: {
        Args: { p_bucket: string; p_since: string }
        Returns: Json
      }
      partner_browse_places: {
        Args: {
          p_categories: string[] | null
          p_lat: number
          p_limit: number
          p_lng: number
          p_offset: number
          p_radius_m: number
          p_sort: string
        }
        Returns: {
          business_status: string | null
          category: string | null
          distance_m: number
          id: string
          location: Json | null
          name: string
          rating: number | null
          rating_count: number | null
          saves: number
          types: Json | null
        }[]
      }
      recognition_channel: {
        Args: { p_owner_user_id: string }
        Returns: string
      }
      recognition_ops_dependencies: { Args: { p_since: string }; Returns: Json }
      recognition_ops_detail: { Args: { p_task_id: string }; Returns: Json }
      recognition_ops_list: { Args: { p_limit: number }; Returns: Json }
      recognition_ops_stats: {
        Args: { p_bucket: string; p_since: string }
        Returns: Json
      }
      recognition_source_platform: {
        Args: { p_source_url: string }
        Returns: string
      }
      recognition_source_type: {
        Args: { p_source_url: string }
        Returns: string
      }
      recover_stale_recognitions: {
        Args: { p_claim_limit?: number; p_stale_after_milliseconds: number }
        Returns: {
          available_at: string
          created_at: string
          error_message: string | null
          finished_at: string | null
          id: string
          idempotency_key: string | null
          options: Json
          owner_user_id: string
          result_id: string | null
          retry_count: number
          source_media: Json | null
          source_url: string
          started_at: string | null
          status: string
          updated_at: string
        }[]
        SetofOptions: {
          from: "*"
          to: "recognition_tasks"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      reserve_google_api_calls: {
        Args: { p_monthly_limit: number; p_sku: string; p_wanted: number }
        Returns: number
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {},
  },
} as const
