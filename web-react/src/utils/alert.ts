import Swal from 'sweetalert2';
import withReactContent from 'sweetalert2-react-content';

const MySwal = withReactContent(Swal);

// Base theme for Marketables
export const Toast = MySwal.mixin({
  toast: true,
  position: 'top-end',
  showConfirmButton: false,
  timer: 3000,
  timerProgressBar: true,
  background: '#161616',
  color: '#ffffff',
  didOpen: (toast) => {
    toast.onmouseenter = Swal.stopTimer;
    toast.onmouseleave = Swal.resumeTimer;
  }
});

export const ThemedAlert = MySwal.mixin({
  background: '#161616',
  color: '#ffffff',
  confirmButtonColor: '#E2F835',
  cancelButtonColor: '#333333',
  customClass: {
    confirmButton: 'bg-[#E2F835] text-[#111111] font-bold px-6 py-2.5 rounded-xl hover:bg-[#d4e92a]',
    cancelButton: 'bg-[#333333] text-white font-medium px-6 py-2.5 rounded-xl ml-3 hover:bg-[#444444]',
    popup: 'border border-white/10 rounded-2xl',
  },
  buttonsStyling: false,
});
