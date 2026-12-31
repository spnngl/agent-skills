diesel::table! {
    accounts (id) {
        id -> BigInt,
        name -> Text,
        bytes_sent -> Integer,
    }
}

diesel::table! {
    messages (id) {
        id -> BigInt,
        account_id -> BigInt,
        recipient -> Text,
        state -> Text,
        created_at -> Text,
    }
}

diesel::table! {
    suppressions (id) {
        id -> BigInt,
        address -> Nullable<Text>,
        domain -> Nullable<Text>,
    }
}

diesel::joinable!(messages -> accounts (account_id));
diesel::allow_tables_to_appear_in_same_query!(accounts, messages, suppressions);
