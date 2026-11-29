// config.js
const config = {
    idCardSettings: {
        closeKey: 'Backspace',
        autoClose: {
            status: false, // or true
            time: 3000
        }
    },
    licenses: {
        'id_card': {
            header: 'Resmi Kimlik Kartı', // [Huso] Endcore: koyu kart, dış resim yok
            background: '#0c1a24',
            backgroundImage: '',
            prop: 'prop_franklin_dl'
        },
        'driver_license': {
            header: 'Sürücü Belgesi',
            background: '#22140f',
            backgroundImage: '',
            prop: 'prop_franklin_dl',
        },
        'weaponlicense': {
            header: 'Silah Ruhsatı',
            background: '#0d1f16',
            backgroundImage: '',
            prop: 'prop_franklin_dl',
        },
        'lawyerpass': {
            header: 'Avukat Kartı',
            background: '#231b0c',
            backgroundImage: '',
            prop: 'prop_cs_r_business_card'
        }
    }
};

export default config;
